//+------------------------------------------------------------------+
//|                                              WyckoffRegime.mqh  |
//|   Heuristic market-regime classifier used as a Wyckoff-inspired |
//|   context filter (Accumulation / Distribution / Markup /        |
//|   Markdown / Undefined). This is NOT a full Wyckoff schematic   |
//|   detector (no Phase A-E / Spring / SOS / UTAD labeling) - it   |
//|   is a rules-based approximation that gates the entry module.   |
//+------------------------------------------------------------------+
#include "Enums.mqh"
#include "RangeDetector.mqh"

//+------------------------------------------------------------------+
//| Counts consecutive closed-bar closes strictly above/below level, |
//| starting from the most recently closed bar (shift 1).            |
//+------------------------------------------------------------------+
int CountConsecutiveClosesBeyond(const string symbol,const ENUM_TIMEFRAMES tf,
                                  const double level,const bool above,const int maxBars)
  {
   double closes[];
   ArraySetAsSeries(closes,true);
   if(CopyClose(symbol,tf,1,maxBars,closes)<=0)
      return 0;

   int count=0;
   for(int i=0;i<ArraySize(closes);i++)
     {
      const bool beyond = above ? (closes[i]>level) : (closes[i]<level);
      if(!beyond)
         break;
      count++;
     }
   return count;
  }

//+------------------------------------------------------------------+
//| True if price has not reverted back inside the previously active |
//| range, i.e. the prior Markup/Markdown trend still looks intact.  |
//+------------------------------------------------------------------+
bool IsTrendStillIntact(const SRegimeState &prevState,const string symbol,const ENUM_TIMEFRAMES tf)
  {
   double closes[];
   ArraySetAsSeries(closes,true);
   if(CopyClose(symbol,tf,1,1,closes)<=0)
      return false;
   const double lastClose=closes[0];

   if(prevState.regime==REGIME_MARKUP)
      return lastClose>prevState.activeRange.rangeLow;
   if(prevState.regime==REGIME_MARKDOWN)
      return lastClose<prevState.activeRange.rangeHigh;
   return false;
  }

//+------------------------------------------------------------------+
//| Classifies the current market regime. Recomputes the range each  |
//| call (cheap: O(lookbackBars)); intended to be called once per    |
//| new closed bar, not per tick.                                    |
//+------------------------------------------------------------------+
SRegimeState ClassifyRegime(const SRegimeState &prevState,const string symbol,const ENUM_TIMEFRAMES tf,
                             const int atrHandle,const int lookbackBars,
                             const double minATRMult,const double maxATRMult,
                             const double testTolerancePct,const int breakoutConfirmBars,
                             const double volClimaxMult)
  {
   SRegimeState state;
   // Range window excludes the last breakoutConfirmBars bars (starts at
   // breakoutConfirmBars+1) so that a close in the confirmation zone can
   // actually be detected as beyond the range - otherwise a trailing
   // max/min that already includes that same bar could never be beaten by it.
   const SRange range=DetectRange(symbol,tf,breakoutConfirmBars+1,lookbackBars,atrHandle,
                                   testTolerancePct,minATRMult,maxATRMult);

   if(!range.isValid)
     {
      // Either too tight (chop) or too wide (already trending strongly).
      // Keep riding a Markup/Markdown regime if the trend still looks intact,
      // instead of flapping back to Undefined every time the range check fails.
      if((prevState.regime==REGIME_MARKUP || prevState.regime==REGIME_MARKDOWN)
         && IsTrendStillIntact(prevState,symbol,tf))
        {
         // Keep the range frozen at its breakout-time boundaries rather than
         // overwriting it with the newly (invalid) detected range, which
         // would drift every bar as the lookback window slides forward and
         // make the intact-check keep chasing price during a strong trend.
         state=prevState;
         state.barsSinceBreakout++;
         return state;
        }

      state.regime=REGIME_UNDEFINED;
      state.activeRange=range;
      state.lastRegimeChangeTime=TimeCurrent();
      return state;
     }

// --- Breakout check first: are we already outside the range with confirmation? ---
   const int closesAboveHigh=CountConsecutiveClosesBeyond(symbol,tf,range.rangeHigh,true,breakoutConfirmBars);
   const int closesBelowLow =CountConsecutiveClosesBeyond(symbol,tf,range.rangeLow,false,breakoutConfirmBars);

   if(closesAboveHigh>=breakoutConfirmBars)
     {
      state.regime=REGIME_MARKUP;
      state.activeRange=range;
      state.breakoutLevel=range.rangeHigh;
      state.barsSinceBreakout=(prevState.regime==REGIME_MARKUP)?prevState.barsSinceBreakout+1:1;
      state.lastRegimeChangeTime=(prevState.regime==REGIME_MARKUP)?prevState.lastRegimeChangeTime:TimeCurrent();
      return state;
     }

   if(closesBelowLow>=breakoutConfirmBars)
     {
      state.regime=REGIME_MARKDOWN;
      state.activeRange=range;
      state.breakoutLevel=range.rangeLow;
      state.barsSinceBreakout=(prevState.regime==REGIME_MARKDOWN)?prevState.barsSinceBreakout+1:1;
      state.lastRegimeChangeTime=(prevState.regime==REGIME_MARKDOWN)?prevState.lastRegimeChangeTime:TimeCurrent();
      return state;
     }

   double closes[];
   ArraySetAsSeries(closes,true);
   if(CopyClose(symbol,tf,1,1,closes)<=0)
      return state; // regime stays REGIME_UNDEFINED (default)

   const double lastClose=closes[0];

// --- Pending breakout: price already poked beyond a boundary but hasn't
// --- accumulated breakoutConfirmBars closes yet. Pass the previous regime
// --- through unchanged instead of scoring position-in-range (which assumes
// --- price is actually inside the range) - this lets SignalEngine still see
// --- REGIME_ACCUMULATION/REGIME_DISTRIBUTION on the single bar that crosses
// --- the boundary, so the breakout signal can fire on that same bar.
   if(lastClose>range.rangeHigh || lastClose<range.rangeLow)
     {
      state=prevState;
      state.activeRange=range;
      return state;
     }

// --- Still inside range: classify Accumulation vs Distribution by position + volume clues ---
   const double positionInRange=(lastClose-range.rangeLow)/range.widthPrice; // 0..1

   const double avgLowVol =(range.lowTestCount >0)?range.volAtLowTests /range.lowTestCount :0.0;
   const double avgHighVol=(range.highTestCount>0)?range.volAtHighTests/range.highTestCount:0.0;
   const bool lowClimactic =(range.lowTestCount >0) && (avgLowVol >range.avgVolumeInRange*volClimaxMult);
   const bool highClimactic=(range.highTestCount>0) && (avgHighVol>range.avgVolumeInRange*volClimaxMult);

   int score=0;
   if(positionInRange<0.35)
      score++;                    // price sitting in lower third -> accumulation clue
   if(positionInRange>0.65)
      score--;                    // price sitting in upper third -> distribution clue
   if(lowClimactic)
      score++;                    // climactic volume tagging the low -> absorption/accum clue
   if(highClimactic)
      score--;                    // climactic volume tagging the high -> distribution clue
   if(range.lowTestCount>range.highTestCount)
      score++;                    // more tests/support of low = base-building
   if(range.highTestCount>range.lowTestCount)
      score--;

   ENUM_MARKET_REGIME regime=REGIME_UNDEFINED;
   if(score>=1)
      regime=REGIME_ACCUMULATION;
   else if(score<=-1)
      regime=REGIME_DISTRIBUTION;

   state.regime=regime;
   state.activeRange=range;
   state.barsSinceBreakout=0;
   state.breakoutLevel=0.0;
   state.lastRegimeChangeTime=(prevState.regime==regime)?prevState.lastRegimeChangeTime:TimeCurrent();
   return state;
  }
//+------------------------------------------------------------------+
