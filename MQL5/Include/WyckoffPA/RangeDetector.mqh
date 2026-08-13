//+------------------------------------------------------------------+
//|                                              RangeDetector.mqh  |
//|   Trading-range detection over a lookback window, normalized    |
//|   by ATR so it works across instruments/timeframes.             |
//+------------------------------------------------------------------+
#include "Enums.mqh"
#include "Utils.mqh"

//+------------------------------------------------------------------+
//| Detects a trading range over lookbackBars closed bars, starting  |
//| startShift bars back from the current (still-forming) bar.       |
//|                                                                    |
//| startShift matters: callers that will later test whether recent  |
//| closes broke out *beyond* this range must exclude those same     |
//| recent bars from the range window itself (startShift = number of |
//| recent bars to exclude + 1). Otherwise the range's high/low is   |
//| a trailing max/min that always already includes the "breakout"   |
//| bar, and a close can never be detected as beyond it.             |
//|                                                                    |
//| "Tests" of the boundaries are counted using a tolerance band     |
//| (testTolerancePct of the range width) since retests rarely tag   |
//| the exact extreme.                                               |
//+------------------------------------------------------------------+
SRange DetectRange(const string symbol,const ENUM_TIMEFRAMES tf,const int startShift,const int lookbackBars,
                    const int atrHandle,const double testTolerancePct,
                    const double minATRMult,const double maxATRMult)
  {
   SRange result;

   double highs[], lows[];
   long   vols[];
   ArraySetAsSeries(highs,true);
   ArraySetAsSeries(lows,true);
   ArraySetAsSeries(vols,true);

   if(CopyHigh(symbol,tf,startShift,lookbackBars,highs)<=0)
      return result;
   if(CopyLow(symbol,tf,startShift,lookbackBars,lows)<=0)
      return result;
   if(CopyTickVolume(symbol,tf,startShift,lookbackBars,vols)<=0)
      return result;

   const int n=ArraySize(highs);
   if(n<lookbackBars || ArraySize(lows)<n || ArraySize(vols)<n)
      return result;

   double rangeHigh=highs[0];
   double rangeLow =lows[0];
   double volSum   =0.0;
   for(int i=0;i<n;i++)
     {
      if(highs[i]>rangeHigh)
         rangeHigh=highs[i];
      if(lows[i]<rangeLow)
         rangeLow=lows[i];
      volSum+=(double)vols[i];
     }

   const double widthPrice=rangeHigh-rangeLow;
   const double atr=GetATRValue(atrHandle,1);
   if(atr<=0.0 || widthPrice<=0.0)
      return result;

   const double widthInATR=widthPrice/atr;
   const bool   isValid=(widthInATR>=minATRMult && widthInATR<=maxATRMult);

   const double tolerance=widthPrice*testTolerancePct;
   double volAtHighTests=0.0, volAtLowTests=0.0;
   int    highTestCount=0, lowTestCount=0;
   for(int i=0;i<n;i++)
     {
      if(lows[i]<=rangeLow+tolerance)
        {
         lowTestCount++;
         volAtLowTests+=(double)vols[i];
        }
      if(highs[i]>=rangeHigh-tolerance)
        {
         highTestCount++;
         volAtHighTests+=(double)vols[i];
        }
     }

   result.rangeHigh        = rangeHigh;
   result.rangeLow         = rangeLow;
   result.widthPrice       = widthPrice;
   result.widthInATR       = widthInATR;
   result.avgVolumeInRange = volSum/n;
   result.volAtHighTests   = volAtHighTests;
   result.volAtLowTests    = volAtLowTests;
   result.highTestCount    = highTestCount;
   result.lowTestCount     = lowTestCount;
   result.isValid          = isValid;
   return result;
  }
//+------------------------------------------------------------------+
