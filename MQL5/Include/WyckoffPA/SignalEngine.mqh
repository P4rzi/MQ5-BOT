//+------------------------------------------------------------------+
//|                                               SignalEngine.mqh  |
//|   Price-action breakout entry signal, gated by the current       |
//|   Wyckoff-inspired regime. v1 = breakout-with-close-confirmation |
//|   only (no pullback entries - planned for a later v1.1).         |
//+------------------------------------------------------------------+
#include "Enums.mqh"

//+------------------------------------------------------------------+
//| Evaluates the last two closed bars for a confirmed breakout of   |
//| the active range, only in the direction the current regime       |
//| permits. Longs are only reachable in Accumulation/Markup, shorts |
//| only in Distribution/Markdown - the gating is structural.        |
//+------------------------------------------------------------------+
ENUM_SIGNAL EvaluateSignal(const SRegimeState &state,const string symbol,const ENUM_TIMEFRAMES tf)
  {
   if(!state.activeRange.isValid)
      return SIGNAL_NONE;

   double closes[];
   ArraySetAsSeries(closes,true);
   if(CopyClose(symbol,tf,1,2,closes)<=0 || ArraySize(closes)<2)
      return SIGNAL_NONE;

   const double lastClose=closes[0]; // most recently closed bar
   const double prevClose=closes[1]; // bar before that

   if(state.regime==REGIME_ACCUMULATION || state.regime==REGIME_MARKUP)
     {
      if(prevClose<=state.activeRange.rangeHigh && lastClose>state.activeRange.rangeHigh)
         return SIGNAL_LONG_BREAKOUT;
     }

   if(state.regime==REGIME_DISTRIBUTION || state.regime==REGIME_MARKDOWN)
     {
      if(prevClose>=state.activeRange.rangeLow && lastClose<state.activeRange.rangeLow)
         return SIGNAL_SHORT_BREAKOUT;
     }

   return SIGNAL_NONE;
  }
//+------------------------------------------------------------------+
