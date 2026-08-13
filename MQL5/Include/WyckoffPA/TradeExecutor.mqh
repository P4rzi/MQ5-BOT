//+------------------------------------------------------------------+
//|                                              TradeExecutor.mqh  |
//|   Thin wrapper around CTrade so OnTick stays short and all order-|
//|   send error handling lives in one place.                        |
//+------------------------------------------------------------------+
#include <Trade/Trade.mqh>
#include "Enums.mqh"

//+------------------------------------------------------------------+
//| Executes a validated trade plan. Returns true on success.        |
//+------------------------------------------------------------------+
bool ExecuteTrade(CTrade &trade,const string symbol,const STradePlan &plan)
  {
   if(!plan.valid || plan.signal==SIGNAL_NONE)
      return false;

   bool sent=false;
   if(plan.signal==SIGNAL_LONG_BREAKOUT)
      sent=trade.Buy(plan.lotSize,symbol,0.0,plan.stopLoss,plan.takeProfit);
   else if(plan.signal==SIGNAL_SHORT_BREAKOUT)
      sent=trade.Sell(plan.lotSize,symbol,0.0,plan.stopLoss,plan.takeProfit);

   if(!sent)
      PrintFormat("WyckoffPA: order send failed for %s, retcode=%d, comment=%s",
                  symbol,trade.ResultRetcode(),trade.ResultRetcodeDescription());

   return sent;
  }
//+------------------------------------------------------------------+
