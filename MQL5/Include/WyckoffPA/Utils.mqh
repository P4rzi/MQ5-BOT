//+------------------------------------------------------------------+
//|                                                       Utils.mqh |
//|                          Generic helper functions for WyckoffPA |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| Returns true exactly once per newly closed bar on the given      |
//| symbol/period. Caller must persist lastBarTime across calls.     |
//+------------------------------------------------------------------+
bool IsNewBar(const string symbol,const ENUM_TIMEFRAMES period,datetime &lastBarTime)
  {
   const datetime currentBarTime = iTime(symbol,period,0);
   if(currentBarTime==0)
      return false; // history not ready yet

   if(currentBarTime!=lastBarTime)
     {
      lastBarTime=currentBarTime;
      return true;
     }
   return false;
  }

//+------------------------------------------------------------------+
//| Reads a single ATR value from an already-created indicator handle|
//+------------------------------------------------------------------+
double GetATRValue(const int atrHandle,const int shift)
  {
   double buf[];
   ArraySetAsSeries(buf,true);
   if(CopyBuffer(atrHandle,0,shift,1,buf)<=0)
      return 0.0;
   return buf[0];
  }
//+------------------------------------------------------------------+
