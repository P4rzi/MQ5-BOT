//+------------------------------------------------------------------+
//|                                                 WyckoffPA_EA.mq5 |
//|   Wyckoff-inspired regime filter (Accumulation/Distribution/     |
//|   Markup/Markdown) gating a price-action breakout entry, with    |
//|   ATR-based risk management. Single symbol per chart instance.   |
//|                                                                    |
//|   Regime classification is a heuristic approximation, not a full |
//|   Wyckoff schematic detector (no Phase A-E / Spring / SOS / UTAD |
//|   labeling) - see docs/VALIDATION.md before trading it live.     |
//+------------------------------------------------------------------+
#property strict
#property version   "1.00"

#include <Trade/Trade.mqh>
#include <WyckoffPA/Enums.mqh>
#include <WyckoffPA/Utils.mqh>
#include <WyckoffPA/RangeDetector.mqh>
#include <WyckoffPA/WyckoffRegime.mqh>
#include <WyckoffPA/SignalEngine.mqh>
#include <WyckoffPA/RiskManager.mqh>
#include <WyckoffPA/TradeExecutor.mqh>

//--- Regime / Range detection
input int    InpRangeLookbackBars   = 50;     // bars to scan for range high/low
input double InpRangeMinATRMult     = 1.0;    // min range width in ATRs (avoid micro-noise ranges)
input double InpRangeMaxATRMult     = 3.0;    // max range width in ATRs to still call it "ranging"
input double InpTestTolerancePct    = 0.10;   // % of range width defining "near the boundary" for a test
input int    InpBreakoutConfirmBars = 2;      // consecutive closes beyond boundary to confirm breakout
input double InpVolClimaxMult       = 1.5;    // multiple of avg range volume to call a test "climactic"

//--- ATR / volatility
input int                InpATRPeriod    = 14;
input ENUM_TIMEFRAMES    InpATRTimeframe = PERIOD_CURRENT;

//--- Risk management
input double InpRiskPercent      = 1.0;    // % of account balance risked per trade
input double InpATRStopMult      = 1.5;    // stop distance = ATR * this multiple
input double InpRMultipleTP      = 2.0;    // take-profit = R-multiple of stop distance
input int    InpMaxSpreadPoints  = 50;     // reject entries if spread exceeds this
input int    InpMaxOpenPositions = 1;      // this-symbol position cap
input ulong  InpMagicNumber      = 20260813;

//--- Execution
input int    InpSlippagePoints = 20;

CTrade       g_trade;
int          g_atrHandle = INVALID_HANDLE;
SRegimeState g_regimeState;
datetime     g_lastBarTime = 0;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
  {
   g_atrHandle = iATR(_Symbol, InpATRTimeframe, InpATRPeriod);
   if(g_atrHandle == INVALID_HANDLE)
     {
      Print("WyckoffPA: failed to create ATR indicator handle");
      return INIT_FAILED;
     }

   g_trade.SetExpertMagicNumber(InpMagicNumber);
   g_trade.SetDeviationInPoints(InpSlippagePoints);

   g_regimeState = SRegimeState();
   g_lastBarTime = 0;

   PrintFormat("WyckoffPA: init on %s tick_value=%.5f tick_value_loss=%.5f tick_size=%.5f stops_level=%d",
               _Symbol,
               SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE),
               SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE_LOSS),
               SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE),
               (int)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL));

   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   if(g_atrHandle != INVALID_HANDLE)
      IndicatorRelease(g_atrHandle);
  }

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
  {
   if(!IsNewBar(_Symbol, _Period, g_lastBarTime))
      return; // evaluate regime/signal only once per closed bar

   g_regimeState = ClassifyRegime(g_regimeState, _Symbol, _Period, g_atrHandle,
                                   InpRangeLookbackBars, InpRangeMinATRMult, InpRangeMaxATRMult,
                                   InpTestTolerancePct, InpBreakoutConfirmBars, InpVolClimaxMult);

   const ENUM_SIGNAL signal = EvaluateSignal(g_regimeState, _Symbol, _Period);
   if(signal == SIGNAL_NONE)
      return;

   const STradePlan plan = BuildTradePlan(signal, _Symbol, g_atrHandle,
                                           InpATRStopMult, InpRMultipleTP, InpRiskPercent,
                                           InpMaxSpreadPoints, InpMaxOpenPositions, InpMagicNumber);
   if(!plan.valid)
      return;

   ExecuteTrade(g_trade, _Symbol, plan);
  }
//+------------------------------------------------------------------+
