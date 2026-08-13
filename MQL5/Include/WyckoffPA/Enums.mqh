//+------------------------------------------------------------------+
//|                                                       Enums.mqh |
//|            Core enums and data structures for WyckoffPA EA      |
//+------------------------------------------------------------------+
//--- Market regime classification (heuristic approximation, not full
//--- Wyckoff Phase A-E / Spring / UTAD detection)
enum ENUM_MARKET_REGIME
  {
   REGIME_UNDEFINED = 0,   // no clear range or trend context yet
   REGIME_ACCUMULATION,    // basing near range low, volume clues bullish
   REGIME_MARKUP,          // confirmed breakout above range, uptrend persistence
   REGIME_DISTRIBUTION,    // basing near range high, volume clues bearish
   REGIME_MARKDOWN         // confirmed breakdown below range, downtrend persistence
  };

//--- Entry signal type
enum ENUM_SIGNAL
  {
   SIGNAL_NONE = 0,
   SIGNAL_LONG_BREAKOUT,
   SIGNAL_SHORT_BREAKOUT
  };

//--- Detected trading range
struct SRange
  {
   double            rangeHigh;         // highest high over lookback
   double            rangeLow;          // lowest low over lookback
   double            widthPrice;        // rangeHigh - rangeLow
   double            widthInATR;        // widthPrice / ATR (timeframe/instrument-independent sizing)
   double            avgVolumeInRange;  // mean tick volume across the range window
   double            volAtHighTests;    // aggregated tick volume on bars that tagged rangeHigh
   double            volAtLowTests;     // aggregated tick volume on bars that tagged rangeLow
   int               highTestCount;     // number of bars that tested the high
   int               lowTestCount;      // number of bars that tested the low
   bool              isValid;           // false if width too small/large relative to ATR

                     SRange()
     {
      rangeHigh        = 0.0;
      rangeLow         = 0.0;
      widthPrice       = 0.0;
      widthInATR       = 0.0;
      avgVolumeInRange = 0.0;
      volAtHighTests   = 0.0;
      volAtLowTests    = 0.0;
      highTestCount    = 0;
      lowTestCount     = 0;
      isValid          = false;
     }
  };

//--- Aggregated regime state, persisted across ticks/bars
struct SRegimeState
  {
   ENUM_MARKET_REGIME regime;
   SRange            activeRange;
   int               barsSinceBreakout;   // for markup/markdown follow-through tracking
   double            breakoutLevel;       // the range boundary that was broken
   datetime          lastRegimeChangeTime;

                     SRegimeState()
     {
      regime               = REGIME_UNDEFINED;
      barsSinceBreakout    = 0;
      breakoutLevel        = 0.0;
      lastRegimeChangeTime = 0;
     }
  };

//--- Computed risk/trade parameters for a candidate entry
struct STradePlan
  {
   ENUM_SIGNAL       signal;
   double            entryPrice;
   double            stopLoss;
   double            takeProfit;
   double            stopDistance;   // in price
   double            lotSize;
   double            riskMoney;      // account currency amount risked
   bool              valid;

                     STradePlan()
     {
      signal       = SIGNAL_NONE;
      entryPrice   = 0.0;
      stopLoss     = 0.0;
      takeProfit   = 0.0;
      stopDistance = 0.0;
      lotSize      = 0.0;
      riskMoney    = 0.0;
      valid        = false;
     }
  };
//+------------------------------------------------------------------+
