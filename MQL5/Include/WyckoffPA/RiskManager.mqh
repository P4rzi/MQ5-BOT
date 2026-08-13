//+------------------------------------------------------------------+
//|                                                RiskManager.mqh  |
//|   ATR-based stop sizing, fixed-percent position sizing, and      |
//|   R-multiple take-profit. All safety checks (spread, existing    |
//|   position count, broker minimum stop) live here as well.        |
//+------------------------------------------------------------------+
#include "Enums.mqh"
#include "Utils.mqh"

//+------------------------------------------------------------------+
//| Number of open positions on symbol carrying the given magic.     |
//+------------------------------------------------------------------+
int PositionsOnSymbolCount(const string symbol,const ulong magicNumber)
  {
   int count=0;
   for(int i=0;i<PositionsTotal();i++)
     {
      const ulong ticket=PositionGetTicket(i);
      if(ticket==0 || !PositionSelectByTicket(ticket))
         continue;
      if(PositionGetString(POSITION_SYMBOL)!=symbol)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC)==magicNumber)
         count++;
     }
   return count;
  }

//+------------------------------------------------------------------+
//| Tick value used to size against a loss (stop-loss distance).     |
//| SYMBOL_TRADE_TICK_VALUE_LOSS is more correct when profit/loss    |
//| tick values differ (some CFDs); falls back to the plain tick     |
//| value on older terminal builds or symbols without the variant.   |
//+------------------------------------------------------------------+
double GetLossTickValue(const string symbol)
  {
   double lossTickValue=SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_VALUE_LOSS);
   if(lossTickValue>0.0)
      return lossTickValue;
   return SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_VALUE);
  }

//+------------------------------------------------------------------+
//| Computes a lot size sized to risk riskPercent of account balance |
//| given a stop distance in price, rounded/clamped to the symbol's  |
//| volume constraints.                                              |
//+------------------------------------------------------------------+
double ComputeLotSize(const string symbol,const double stopDistancePrice,const double riskPercent)
  {
   if(stopDistancePrice<=0.0)
      return 0.0;

   const double balance  =AccountInfoDouble(ACCOUNT_BALANCE);
   const double riskMoney=balance*(riskPercent/100.0);

   const double tickValue=GetLossTickValue(symbol);
   const double tickSize =SymbolInfoDouble(symbol,SYMBOL_TRADE_TICK_SIZE);
   if(tickValue<=0.0 || tickSize<=0.0)
      return 0.0;

   const double stopValuePerLot=(stopDistancePrice/tickSize)*tickValue;
   if(stopValuePerLot<=0.0)
      return 0.0;

   double rawLots=riskMoney/stopValuePerLot;

   const double lotStep=SymbolInfoDouble(symbol,SYMBOL_VOLUME_STEP);
   const double minLot =SymbolInfoDouble(symbol,SYMBOL_VOLUME_MIN);
   const double maxLot =SymbolInfoDouble(symbol,SYMBOL_VOLUME_MAX);
   if(lotStep<=0.0)
      return 0.0;

   double lots=MathFloor(rawLots/lotStep)*lotStep;
   lots=MathMax(lots,0.0);
   lots=MathMin(lots,maxLot);
   if(lots<minLot)
      return 0.0; // risk too small to size a meaningful position at this stop distance

   return lots;
  }

//+------------------------------------------------------------------+
//| Builds a full trade plan (entry/SL/TP/lots) for a signal, or      |
//| returns an invalid plan if any safety check fails.                |
//+------------------------------------------------------------------+
STradePlan BuildTradePlan(const ENUM_SIGNAL signal,const string symbol,const int atrHandle,
                           const double atrStopMult,const double rMultipleTP,const double riskPercent,
                           const int maxSpreadPoints,const int maxOpenPositions,const ulong magicNumber)
  {
   STradePlan plan;
   if(signal==SIGNAL_NONE)
      return plan;

   if(PositionsOnSymbolCount(symbol,magicNumber)>=maxOpenPositions)
      return plan;

   const double point=SymbolInfoDouble(symbol,SYMBOL_POINT);
   const double ask  =SymbolInfoDouble(symbol,SYMBOL_ASK);
   const double bid  =SymbolInfoDouble(symbol,SYMBOL_BID);
   if(point<=0.0 || ask<=0.0 || bid<=0.0)
      return plan;

   const double spreadPoints=(ask-bid)/point;
   if(spreadPoints>maxSpreadPoints)
      return plan;

   const double atr=GetATRValue(atrHandle,1);
   if(atr<=0.0)
      return plan;

   double stopDistance=atr*atrStopMult;

// Enforce broker minimum stop level
   const long   minStopPoints=SymbolInfoInteger(symbol,SYMBOL_TRADE_STOPS_LEVEL);
   const double minStopPrice =minStopPoints*point;
   if(stopDistance<minStopPrice)
      stopDistance=minStopPrice;
   if(stopDistance<=0.0)
      return plan;

   double entry, sl, tp;
   if(signal==SIGNAL_LONG_BREAKOUT)
     {
      entry=ask;
      sl=entry-stopDistance;
      tp=entry+stopDistance*rMultipleTP;
     }
   else // SIGNAL_SHORT_BREAKOUT
     {
      entry=bid;
      sl=entry+stopDistance;
      tp=entry-stopDistance*rMultipleTP;
     }

   const double lots=ComputeLotSize(symbol,stopDistance,riskPercent);
   if(lots<=0.0)
      return plan;

   plan.signal      =signal;
   plan.entryPrice  =entry;
   plan.stopLoss    =sl;
   plan.takeProfit  =tp;
   plan.stopDistance=stopDistance;
   plan.lotSize     =lots;
   plan.riskMoney   =AccountInfoDouble(ACCOUNT_BALANCE)*(riskPercent/100.0);
   plan.valid       =true;
   return plan;
  }
//+------------------------------------------------------------------+
