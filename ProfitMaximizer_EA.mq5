//+------------------------------------------------------------------+
//|                                           ProfitMaximizer_EA.mq5 |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property description "Advanced Profit Maximization Strategy for Consistent Returns"

//--- Include necessary libraries
#include <Trade\Trade.mqh>
#include <Trade\SymbolInfo.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\OrderInfo.mqh>

//--- Input parameters
input group "=== RISK MANAGEMENT ==="
input double   InpLotSize = 0.1;                    // Lot size
input double   InpRiskPercent = 2.0;                // Risk percentage per trade
input double   InpMaxSpread = 30;                   // Maximum spread in points
input int      InpMaxPositions = 3;                 // Maximum concurrent positions
input double   InpStopLoss = 50;                    // Stop loss in points
input double   InpTakeProfit = 100;                 // Take profit in points

input group "=== PROFIT OPTIMIZATION ==="
input bool     InpUseTrailingStop = true;           // Use trailing stop
input double   InpTrailingStart = 20;               // Trailing start in points
input double   InpTrailingStep = 10;                // Trailing step in points
input bool     InpUseBreakEven = true;              // Use break-even
input double   InpBreakEvenLevel = 15;              // Break-even level in points
input bool     InpUsePartialClose = true;           // Use partial position closing
input double   InpPartialClosePercent = 50;         // Partial close percentage

input group "=== TRADING CONDITIONS ==="
input int      InpMagicNumber = 123456;             // Magic number
input bool     InpTradeOnNewBar = true;             // Trade only on new bar
input int      InpTimeFilterStart = 0;              // Trading start hour (0-23)
input int      InpTimeFilterEnd = 23;               // Trading end hour (0-23)
input bool     InpTradeOnMonday = true;             // Trade on Monday
input bool     InpTradeOnTuesday = true;            // Trade on Tuesday
input bool     InpTradeOnWednesday = true;          // Trade on Wednesday
input bool     InpTradeOnThursday = true;           // Trade on Thursday
input bool     InpTradeOnFriday = true;             // Trade on Friday

input group "=== TECHNICAL INDICATORS ==="
input int      InpRSIPeriod = 14;                   // RSI period
input double   InpRSIOverbought = 70;               // RSI overbought level
input double   InpRSIOversold = 30;                 // RSI oversold level
input int      InpMAFastPeriod = 10;                // Fast MA period
input int      InpMASlowPeriod = 20;                // Slow MA period
input int      InpMACDPeriod = 12;                  // MACD fast period
input int      InpMACDSignal = 9;                   // MACD signal period
input int      InpMACDSlow = 26;                    // MACD slow period

//--- Global variables
CTrade         trade;
CSymbolInfo    symbolInfo;
CPositionInfo  positionInfo;
COrderInfo     orderInfo;

//--- Indicator handles
int            rsiHandle;
int            maFastHandle;
int            maSlowHandle;
int            macdHandle;

//--- Trading variables
datetime       lastBarTime;
double         accountBalance;
double         dailyProfit;
double         weeklyProfit;
double         monthlyProfit;
int            totalTrades;
int            winningTrades;
int            losingTrades;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
    //--- Initialize symbol info
    if(!symbolInfo.Name(_Symbol))
    {
        Print("Error: Failed to initialize symbol info");
        return INIT_FAILED;
    }
    
    //--- Initialize trade object
    trade.SetExpertMagicNumber(InpMagicNumber);
    trade.SetDeviationInPoints(10);
    trade.SetTypeFilling(ORDER_FILLING_FOK);
    
    //--- Initialize indicators
    rsiHandle = iRSI(_Symbol, PERIOD_CURRENT, InpRSIPeriod, PRICE_CLOSE);
    maFastHandle = iMA(_Symbol, PERIOD_CURRENT, InpMAFastPeriod, 0, MODE_EMA, PRICE_CLOSE);
    maSlowHandle = iMA(_Symbol, PERIOD_CURRENT, InpMASlowPeriod, 0, MODE_EMA, PRICE_CLOSE);
    macdHandle = iMACD(_Symbol, PERIOD_CURRENT, InpMACDPeriod, InpMACDSignal, InpMACDSlow, PRICE_CLOSE);
    
    if(rsiHandle == INVALID_HANDLE || maFastHandle == INVALID_HANDLE || 
       maSlowHandle == INVALID_HANDLE || macdHandle == INVALID_HANDLE)
    {
        Print("Error: Failed to create indicator handles");
        return INIT_FAILED;
    }
    
    //--- Initialize trading variables
    lastBarTime = 0;
    accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    dailyProfit = 0;
    weeklyProfit = 0;
    monthlyProfit = 0;
    totalTrades = 0;
    winningTrades = 0;
    losingTrades = 0;
    
    Print("ProfitMaximizer EA initialized successfully");
    return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    //--- Release indicator handles
    if(rsiHandle != INVALID_HANDLE) IndicatorRelease(rsiHandle);
    if(maFastHandle != INVALID_HANDLE) IndicatorRelease(maFastHandle);
    if(maSlowHandle != INVALID_HANDLE) IndicatorRelease(maSlowHandle);
    if(macdHandle != INVALID_HANDLE) IndicatorRelease(macdHandle);
    
    Print("ProfitMaximizer EA deinitialized. Reason: ", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
    //--- Check if new bar
    if(InpTradeOnNewBar && !IsNewBar())
        return;
    
    //--- Check trading conditions
    if(!IsTradingAllowed())
        return;
    
    //--- Update account information
    UpdateAccountInfo();
    
    //--- Manage existing positions
    ManagePositions();
    
    //--- Check for new trading opportunities
    if(CountPositions() < InpMaxPositions)
    {
        CheckTradingSignals();
    }
    
    //--- Update statistics
    UpdateStatistics();
}

//+------------------------------------------------------------------+
//| Check if new bar has formed                                     |
//+------------------------------------------------------------------+
bool IsNewBar()
{
    datetime currentBarTime = iTime(_Symbol, PERIOD_CURRENT, 0);
    if(currentBarTime != lastBarTime)
    {
        lastBarTime = currentBarTime;
        return true;
    }
    return false;
}

//+------------------------------------------------------------------+
//| Check if trading is allowed                                     |
//+------------------------------------------------------------------+
bool IsTradingAllowed()
{
    //--- Check time filter
    MqlDateTime timeStruct;
    TimeToStruct(TimeCurrent(), timeStruct);
    
    if(timeStruct.hour < InpTimeFilterStart || timeStruct.hour > InpTimeFilterEnd)
        return false;
    
    //--- Check day of week
    switch(timeStruct.day_of_week)
    {
        case 1: if(!InpTradeOnMonday) return false; break;
        case 2: if(!InpTradeOnTuesday) return false; break;
        case 3: if(!InpTradeOnWednesday) return false; break;
        case 4: if(!InpTradeOnThursday) return false; break;
        case 5: if(!InpTradeOnFriday) return false; break;
        default: return false;
    }
    
    //--- Check spread
    if(symbolInfo.Spread() > InpMaxSpread)
        return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Update account information                                       |
//+------------------------------------------------------------------+
void UpdateAccountInfo()
{
    double currentBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    double currentEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    
    //--- Calculate daily profit
    static double lastBalance = currentBalance;
    dailyProfit = currentBalance - lastBalance;
    
    //--- Update last balance at start of new day
    MqlDateTime timeStruct;
    TimeToStruct(TimeCurrent(), timeStruct);
    static int lastDay = -1;
    if(lastDay != timeStruct.day)
    {
        lastBalance = currentBalance;
        lastDay = timeStruct.day;
    }
}

//+------------------------------------------------------------------+
//| Count current positions                                          |
//+------------------------------------------------------------------+
int CountPositions()
{
    int count = 0;
    for(int i = 0; i < PositionsTotal(); i++)
    {
        if(positionInfo.SelectByIndex(i))
        {
            if(positionInfo.Symbol() == _Symbol && positionInfo.Magic() == InpMagicNumber)
                count++;
        }
    }
    return count;
}

//+------------------------------------------------------------------+
//| Check trading signals                                            |
//+------------------------------------------------------------------+
void CheckTradingSignals()
{
    //--- Get indicator values
    double rsi[], maFast[], maSlow[], macdMain[], macdSignal[];
    
    if(CopyBuffer(rsiHandle, 0, 0, 3, rsi) < 3) return;
    if(CopyBuffer(maFastHandle, 0, 0, 3, maFast) < 3) return;
    if(CopyBuffer(maSlowHandle, 0, 0, 3, maSlow) < 3) return;
    if(CopyBuffer(macdHandle, 0, 0, 3, macdMain) < 3) return;
    if(CopyBuffer(macdHandle, 1, 0, 3, macdSignal) < 3) return;
    
    //--- Get current price
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    
    //--- Calculate lot size based on risk
    double lotSize = CalculateLotSize();
    
    //--- Check for BUY signal
    if(IsBuySignal(rsi, maFast, maSlow, macdMain, macdSignal))
    {
        double sl = ask - InpStopLoss * _Point;
        double tp = ask + InpTakeProfit * _Point;
        
        if(trade.Buy(lotSize, _Symbol, ask, sl, tp, "ProfitMaximizer Buy"))
        {
            Print("BUY order placed successfully. Lot: ", lotSize, " SL: ", sl, " TP: ", tp);
        }
    }
    
    //--- Check for SELL signal
    if(IsSellSignal(rsi, maFast, maSlow, macdMain, macdSignal))
    {
        double sl = bid + InpStopLoss * _Point;
        double tp = bid - InpTakeProfit * _Point;
        
        if(trade.Sell(lotSize, _Symbol, bid, sl, tp, "ProfitMaximizer Sell"))
        {
            Print("SELL order placed successfully. Lot: ", lotSize, " SL: ", sl, " TP: ", tp);
        }
    }
}

//+------------------------------------------------------------------+
//| Check for BUY signal                                            |
//+------------------------------------------------------------------+
bool IsBuySignal(const double &rsi[], const double &maFast[], const double &maSlow[], 
                 const double &macdMain[], const double &macdSignal[])
{
    //--- RSI oversold
    bool rsiCondition = rsi[0] < InpRSIOversold && rsi[1] >= InpRSIOversold;
    
    //--- Fast MA above Slow MA
    bool maCondition = maFast[0] > maSlow[0] && maFast[1] <= maSlow[1];
    
    //--- MACD bullish crossover
    bool macdCondition = macdMain[0] > macdSignal[0] && macdMain[1] <= macdSignal[1];
    
    //--- All conditions must be true
    return rsiCondition && maCondition && macdCondition;
}

//+------------------------------------------------------------------+
//| Check for SELL signal                                           |
//+------------------------------------------------------------------+
bool IsSellSignal(const double &rsi[], const double &maFast[], const double &maSlow[], 
                  const double &macdMain[], const double &macdSignal[])
{
    //--- RSI overbought
    bool rsiCondition = rsi[0] > InpRSIOverbought && rsi[1] <= InpRSIOverbought;
    
    //--- Fast MA below Slow MA
    bool maCondition = maFast[0] < maSlow[0] && maFast[1] >= maSlow[1];
    
    //--- MACD bearish crossover
    bool macdCondition = macdMain[0] < macdSignal[0] && macdMain[1] >= macdSignal[1];
    
    //--- All conditions must be true
    return rsiCondition && maCondition && macdCondition;
}

//+------------------------------------------------------------------+
//| Calculate lot size based on risk                                |
//+------------------------------------------------------------------+
double CalculateLotSize()
{
    double accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    double riskAmount = accountBalance * InpRiskPercent / 100.0;
    double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
    double stopLossPoints = InpStopLoss * _Point;
    
    double lotSize = riskAmount / (stopLossPoints / tickSize * tickValue);
    
    //--- Normalize lot size
    double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
    double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
    double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
    
    lotSize = MathMax(minLot, MathMin(maxLot, lotSize));
    lotSize = MathRound(lotSize / lotStep) * lotStep;
    
    return lotSize;
}

//+------------------------------------------------------------------+
//| Manage existing positions                                        |
//+------------------------------------------------------------------+
void ManagePositions()
{
    for(int i = PositionsTotal() - 1; i >= 0; i--)
    {
        if(positionInfo.SelectByIndex(i))
        {
            if(positionInfo.Symbol() == _Symbol && positionInfo.Magic() == InpMagicNumber)
            {
                //--- Apply trailing stop
                if(InpUseTrailingStop)
                    ApplyTrailingStop();
                
                //--- Apply break-even
                if(InpUseBreakEven)
                    ApplyBreakEven();
                
                //--- Apply partial close
                if(InpUsePartialClose)
                    ApplyPartialClose();
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Apply trailing stop                                              |
//+------------------------------------------------------------------+
void ApplyTrailingStop()
{
    double currentPrice = (positionInfo.PositionType() == POSITION_TYPE_BUY) ? 
                         SymbolInfoDouble(_Symbol, SYMBOL_BID) : 
                         SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    double openPrice = positionInfo.PriceOpen();
    double currentSL = positionInfo.StopLoss();
    double newSL = 0;
    
    if(positionInfo.PositionType() == POSITION_TYPE_BUY)
    {
        double profit = currentPrice - openPrice;
        if(profit >= InpTrailingStart * _Point)
        {
            newSL = currentPrice - InpTrailingStep * _Point;
            if(newSL > currentSL + InpTrailingStep * _Point)
            {
                trade.PositionModify(positionInfo.Ticket(), newSL, positionInfo.TakeProfit());
            }
        }
    }
    else if(positionInfo.PositionType() == POSITION_TYPE_SELL)
    {
        double profit = openPrice - currentPrice;
        if(profit >= InpTrailingStart * _Point)
        {
            newSL = currentPrice + InpTrailingStep * _Point;
            if(newSL < currentSL - InpTrailingStep * _Point || currentSL == 0)
            {
                trade.PositionModify(positionInfo.Ticket(), newSL, positionInfo.TakeProfit());
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Apply break-even                                                 |
//+------------------------------------------------------------------+
void ApplyBreakEven()
{
    double currentPrice = (positionInfo.PositionType() == POSITION_TYPE_BUY) ? 
                         SymbolInfoDouble(_Symbol, SYMBOL_BID) : 
                         SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    double openPrice = positionInfo.PriceOpen();
    double currentSL = positionInfo.StopLoss();
    
    if(positionInfo.PositionType() == POSITION_TYPE_BUY)
    {
        double profit = currentPrice - openPrice;
        if(profit >= InpBreakEvenLevel * _Point && currentSL < openPrice)
        {
            trade.PositionModify(positionInfo.Ticket(), openPrice, positionInfo.TakeProfit());
        }
    }
    else if(positionInfo.PositionType() == POSITION_TYPE_SELL)
    {
        double profit = openPrice - currentPrice;
        if(profit >= InpBreakEvenLevel * _Point && (currentSL > openPrice || currentSL == 0))
        {
            trade.PositionModify(positionInfo.Ticket(), openPrice, positionInfo.TakeProfit());
        }
    }
}

//+------------------------------------------------------------------+
//| Apply partial close                                              |
//+------------------------------------------------------------------+
void ApplyPartialClose()
{
    double currentPrice = (positionInfo.PositionType() == POSITION_TYPE_BUY) ? 
                         SymbolInfoDouble(_Symbol, SYMBOL_BID) : 
                         SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    double openPrice = positionInfo.PriceOpen();
    double currentProfit = positionInfo.Profit();
    double positionVolume = positionInfo.Volume();
    
    //--- Check if position is profitable enough for partial close
    double profitThreshold = InpTakeProfit * _Point * positionVolume * 0.5; // 50% of TP
    
    if(currentProfit >= profitThreshold)
    {
        double closeVolume = positionVolume * InpPartialClosePercent / 100.0;
        double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
        
        if(closeVolume >= minVolume)
        {
            if(positionInfo.PositionType() == POSITION_TYPE_BUY)
            {
                trade.Sell(closeVolume, _Symbol, currentPrice, 0, 0, "Partial Close");
            }
            else
            {
                trade.Buy(closeVolume, _Symbol, currentPrice, 0, 0, "Partial Close");
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Update statistics                                                |
//+------------------------------------------------------------------+
void UpdateStatistics()
{
    //--- This would typically update performance metrics
    //--- Implementation depends on specific requirements
}

//+------------------------------------------------------------------+
//| Trade transaction event                                          |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction& trans,
                       const MqlTradeRequest& request,
                       const MqlTradeResult& result)
{
    if(trans.type == TRADE_TRANSACTION_DEAL_ADD)
    {
        if(trans.symbol == _Symbol && trans.magic == InpMagicNumber)
        {
            totalTrades++;
            if(trans.profit > 0)
                winningTrades++;
            else if(trans.profit < 0)
                losingTrades++;
        }
    }
}