//+------------------------------------------------------------------+
//|                                            ProfitOptimizer.mq5 |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property description "Advanced Profit Optimization System for Maximum Returns"

//--- Include necessary libraries
#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>

//+------------------------------------------------------------------+
//| Profit Optimization Class                                       |
//+------------------------------------------------------------------+
class CProfitOptimizer
{
private:
    //--- Trailing stop parameters
    double            m_trailingStart;
    double            m_trailingStep;
    double            m_trailingStop;
    bool              m_useTrailingStop;
    
    //--- Break-even parameters
    bool              m_useBreakEven;
    double            m_breakEvenLevel;
    bool              m_breakEvenApplied;
    
    //--- Partial close parameters
    bool              m_usePartialClose;
    double            m_partialClosePercent;
    double            m_partialCloseLevel;
    bool              m_partialCloseApplied;
    
    //--- Take profit optimization
    bool              m_useDynamicTP;
    double            m_tpMultiplier;
    double            m_atrPeriod;
    int               m_atrHandle;
    
    //--- Profit targets
    double            m_dailyProfitTarget;
    double            m_weeklyProfitTarget;
    double            m_monthlyProfitTarget;
    double            m_currentDailyProfit;
    double            m_currentWeeklyProfit;
    double            m_currentMonthlyProfit;
    
    //--- Performance tracking
    int               m_totalTrades;
    int               m_winningTrades;
    int               m_losingTrades;
    double            m_totalProfit;
    double            m_totalLoss;
    double            m_largestWin;
    double            m_largestLoss;
    double            m_winRate;
    double            m_profitFactor;
    
    //--- Market analysis
    double            m_marketVolatility;
    double            m_trendStrength;
    ENUM_TIMEFRAMES   m_analysisTimeframe;
    
public:
    //--- Constructor
    CProfitOptimizer();
    
    //--- Destructor
    ~CProfitOptimizer();
    
    //--- Initialization
    bool              Initialize();
    
    //--- Trailing stop methods
    void              SetTrailingStop(double start, double step);
    void              EnableTrailingStop(bool enable);
    bool              ApplyTrailingStop(ulong ticket);
    void              UpdateTrailingStop(ulong ticket);
    
    //--- Break-even methods
    void              SetBreakEvenLevel(double level);
    void              EnableBreakEven(bool enable);
    bool              ApplyBreakEven(ulong ticket);
    void              UpdateBreakEven(ulong ticket);
    
    //--- Partial close methods
    void              SetPartialClose(double percent, double level);
    void              EnablePartialClose(bool enable);
    bool              ApplyPartialClose(ulong ticket);
    void              UpdatePartialClose(ulong ticket);
    
    //--- Dynamic take profit
    void              EnableDynamicTP(bool enable, double multiplier);
    double            CalculateDynamicTP(ulong ticket);
    void              UpdateTakeProfit(ulong ticket);
    
    //--- Profit target management
    void              SetProfitTargets(double daily, double weekly, double monthly);
    bool              IsDailyTargetReached();
    bool              IsWeeklyTargetReached();
    bool              IsMonthlyTargetReached();
    void              UpdateProfitTargets();
    
    //--- Performance analysis
    void              UpdateTradeStats(double profit);
    double            GetWinRate();
    double            GetProfitFactor();
    double            GetLargestWin();
    double            GetLargestLoss();
    double            GetTotalProfit();
    double            GetTotalLoss();
    
    //--- Market analysis
    void              AnalyzeMarket();
    double            GetMarketVolatility();
    double            GetTrendStrength();
    bool              IsMarketFavorable();
    
    //--- Position management
    void              ManageAllPositions();
    bool              ShouldClosePosition(ulong ticket);
    void              OptimizePosition(ulong ticket);
    
    //--- Getters
    bool              IsTrailingStopEnabled() { return m_useTrailingStop; }
    bool              IsBreakEvenEnabled() { return m_useBreakEven; }
    bool              IsPartialCloseEnabled() { return m_usePartialClose; }
    bool              IsDynamicTPEnabled() { return m_useDynamicTP; }
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CProfitOptimizer::CProfitOptimizer()
{
    m_trailingStart = 20;
    m_trailingStep = 10;
    m_trailingStop = 0;
    m_useTrailingStop = true;
    
    m_useBreakEven = true;
    m_breakEvenLevel = 15;
    m_breakEvenApplied = false;
    
    m_usePartialClose = true;
    m_partialClosePercent = 50;
    m_partialCloseLevel = 30;
    m_partialCloseApplied = false;
    
    m_useDynamicTP = true;
    m_tpMultiplier = 2.0;
    m_atrPeriod = 14;
    m_atrHandle = INVALID_HANDLE;
    
    m_dailyProfitTarget = 1000;
    m_weeklyProfitTarget = 5000;
    m_monthlyProfitTarget = 20000;
    m_currentDailyProfit = 0;
    m_currentWeeklyProfit = 0;
    m_currentMonthlyProfit = 0;
    
    m_totalTrades = 0;
    m_winningTrades = 0;
    m_losingTrades = 0;
    m_totalProfit = 0;
    m_totalLoss = 0;
    m_largestWin = 0;
    m_largestLoss = 0;
    m_winRate = 0;
    m_profitFactor = 0;
    
    m_marketVolatility = 0;
    m_trendStrength = 0;
    m_analysisTimeframe = PERIOD_H1;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CProfitOptimizer::~CProfitOptimizer()
{
    if(m_atrHandle != INVALID_HANDLE)
        IndicatorRelease(m_atrHandle);
}

//+------------------------------------------------------------------+
//| Initialize profit optimizer                                      |
//+------------------------------------------------------------------+
bool CProfitOptimizer::Initialize()
{
    //--- Create ATR indicator for dynamic TP
    m_atrHandle = iATR(_Symbol, m_analysisTimeframe, m_atrPeriod);
    if(m_atrHandle == INVALID_HANDLE)
    {
        Print("Error: Failed to create ATR indicator");
        return false;
    }
    
    Print("Profit Optimizer initialized successfully");
    return true;
}

//+------------------------------------------------------------------+
//| Set trailing stop parameters                                     |
//+------------------------------------------------------------------+
void CProfitOptimizer::SetTrailingStop(double start, double step)
{
    m_trailingStart = start;
    m_trailingStep = step;
}

//+------------------------------------------------------------------+
//| Enable/disable trailing stop                                     |
//+------------------------------------------------------------------+
void CProfitOptimizer::EnableTrailingStop(bool enable)
{
    m_useTrailingStop = enable;
}

//+------------------------------------------------------------------+
//| Apply trailing stop to position                                  |
//+------------------------------------------------------------------+
bool CProfitOptimizer::ApplyTrailingStop(ulong ticket)
{
    if(!m_useTrailingStop) return false;
    
    CPositionInfo posInfo;
    if(!posInfo.SelectByTicket(ticket)) return false;
    
    double currentPrice = (posInfo.PositionType() == POSITION_TYPE_BUY) ? 
                         SymbolInfoDouble(_Symbol, SYMBOL_BID) : 
                         SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    double openPrice = posInfo.PriceOpen();
    double currentSL = posInfo.StopLoss();
    double newSL = 0;
    
    CTrade trade;
    trade.SetExpertMagicNumber(posInfo.Magic());
    
    if(posInfo.PositionType() == POSITION_TYPE_BUY)
    {
        double profit = currentPrice - openPrice;
        if(profit >= m_trailingStart * _Point)
        {
            newSL = currentPrice - m_trailingStep * _Point;
            if(newSL > currentSL + m_trailingStep * _Point || currentSL == 0)
            {
                return trade.PositionModify(ticket, newSL, posInfo.TakeProfit());
            }
        }
    }
    else if(posInfo.PositionType() == POSITION_TYPE_SELL)
    {
        double profit = openPrice - currentPrice;
        if(profit >= m_trailingStart * _Point)
        {
            newSL = currentPrice + m_trailingStep * _Point;
            if(newSL < currentSL - m_trailingStep * _Point || currentSL == 0)
            {
                return trade.PositionModify(ticket, newSL, posInfo.TakeProfit());
            }
        }
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Update trailing stop for all positions                          |
//+------------------------------------------------------------------+
void CProfitOptimizer::UpdateTrailingStop(ulong ticket)
{
    ApplyTrailingStop(ticket);
}

//+------------------------------------------------------------------+
//| Set break-even level                                             |
//+------------------------------------------------------------------+
void CProfitOptimizer::SetBreakEvenLevel(double level)
{
    m_breakEvenLevel = level;
}

//+------------------------------------------------------------------+
//| Enable/disable break-even                                        |
//+------------------------------------------------------------------+
void CProfitOptimizer::EnableBreakEven(bool enable)
{
    m_useBreakEven = enable;
}

//+------------------------------------------------------------------+
//| Apply break-even to position                                     |
//+------------------------------------------------------------------+
bool CProfitOptimizer::ApplyBreakEven(ulong ticket)
{
    if(!m_useBreakEven || m_breakEvenApplied) return false;
    
    CPositionInfo posInfo;
    if(!posInfo.SelectByTicket(ticket)) return false;
    
    double currentPrice = (posInfo.PositionType() == POSITION_TYPE_BUY) ? 
                         SymbolInfoDouble(_Symbol, SYMBOL_BID) : 
                         SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    double openPrice = posInfo.PriceOpen();
    double currentSL = posInfo.StopLoss();
    
    CTrade trade;
    trade.SetExpertMagicNumber(posInfo.Magic());
    
    if(posInfo.PositionType() == POSITION_TYPE_BUY)
    {
        double profit = currentPrice - openPrice;
        if(profit >= m_breakEvenLevel * _Point && currentSL < openPrice)
        {
            m_breakEvenApplied = true;
            return trade.PositionModify(ticket, openPrice, posInfo.TakeProfit());
        }
    }
    else if(posInfo.PositionType() == POSITION_TYPE_SELL)
    {
        double profit = openPrice - currentPrice;
        if(profit >= m_breakEvenLevel * _Point && (currentSL > openPrice || currentSL == 0))
        {
            m_breakEvenApplied = true;
            return trade.PositionModify(ticket, openPrice, posInfo.TakeProfit());
        }
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Update break-even for position                                   |
//+------------------------------------------------------------------+
void CProfitOptimizer::UpdateBreakEven(ulong ticket)
{
    ApplyBreakEven(ticket);
}

//+------------------------------------------------------------------+
//| Set partial close parameters                                     |
//+------------------------------------------------------------------+
void CProfitOptimizer::SetPartialClose(double percent, double level)
{
    m_partialClosePercent = percent;
    m_partialCloseLevel = level;
}

//+------------------------------------------------------------------+
//| Enable/disable partial close                                     |
//+------------------------------------------------------------------+
void CProfitOptimizer::EnablePartialClose(bool enable)
{
    m_usePartialClose = enable;
}

//+------------------------------------------------------------------+
//| Apply partial close to position                                  |
//+------------------------------------------------------------------+
bool CProfitOptimizer::ApplyPartialClose(ulong ticket)
{
    if(!m_usePartialClose || m_partialCloseApplied) return false;
    
    CPositionInfo posInfo;
    if(!posInfo.SelectByTicket(ticket)) return false;
    
    double currentPrice = (posInfo.PositionType() == POSITION_TYPE_BUY) ? 
                         SymbolInfoDouble(_Symbol, SYMBOL_BID) : 
                         SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    double openPrice = posInfo.PriceOpen();
    double currentProfit = posInfo.Profit();
    double positionVolume = posInfo.Volume();
    
    //--- Check if position is profitable enough for partial close
    double profitThreshold = m_partialCloseLevel * _Point * positionVolume;
    
    if(currentProfit >= profitThreshold)
    {
        double closeVolume = positionVolume * m_partialClosePercent / 100.0;
        double minVolume = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
        
        if(closeVolume >= minVolume)
        {
            CTrade trade;
            trade.SetExpertMagicNumber(posInfo.Magic());
            
            if(posInfo.PositionType() == POSITION_TYPE_BUY)
            {
                m_partialCloseApplied = true;
                return trade.Sell(closeVolume, _Symbol, currentPrice, 0, 0, "Partial Close");
            }
            else
            {
                m_partialCloseApplied = true;
                return trade.Buy(closeVolume, _Symbol, currentPrice, 0, 0, "Partial Close");
            }
        }
    }
    
    return false;
}

//+------------------------------------------------------------------+
//| Update partial close for position                                |
//+------------------------------------------------------------------+
void CProfitOptimizer::UpdatePartialClose(ulong ticket)
{
    ApplyPartialClose(ticket);
}

//+------------------------------------------------------------------+
//| Enable/disable dynamic take profit                               |
//+------------------------------------------------------------------+
void CProfitOptimizer::EnableDynamicTP(bool enable, double multiplier)
{
    m_useDynamicTP = enable;
    m_tpMultiplier = multiplier;
}

//+------------------------------------------------------------------+
//| Calculate dynamic take profit                                    |
//+------------------------------------------------------------------+
double CProfitOptimizer::CalculateDynamicTP(ulong ticket)
{
    if(!m_useDynamicTP) return 0;
    
    CPositionInfo posInfo;
    if(!posInfo.SelectByTicket(ticket)) return 0;
    
    double atr[];
    if(CopyBuffer(m_atrHandle, 0, 0, 1, atr) < 1) return 0;
    
    double atrValue = atr[0];
    double dynamicTP = atrValue * m_tpMultiplier / _Point;
    
    return dynamicTP;
}

//+------------------------------------------------------------------+
//| Update take profit for position                                  |
//+------------------------------------------------------------------+
void CProfitOptimizer::UpdateTakeProfit(ulong ticket)
{
    if(!m_useDynamicTP) return;
    
    CPositionInfo posInfo;
    if(!posInfo.SelectByTicket(ticket)) return;
    
    double dynamicTP = CalculateDynamicTP(ticket);
    if(dynamicTP <= 0) return;
    
    double currentPrice = (posInfo.PositionType() == POSITION_TYPE_BUY) ? 
                         SymbolInfoDouble(_Symbol, SYMBOL_BID) : 
                         SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    double newTP = 0;
    if(posInfo.PositionType() == POSITION_TYPE_BUY)
    {
        newTP = currentPrice + dynamicTP * _Point;
    }
    else
    {
        newTP = currentPrice - dynamicTP * _Point;
    }
    
    CTrade trade;
    trade.SetExpertMagicNumber(posInfo.Magic());
    trade.PositionModify(ticket, posInfo.StopLoss(), newTP);
}

//+------------------------------------------------------------------+
//| Set profit targets                                               |
//+------------------------------------------------------------------+
void CProfitOptimizer::SetProfitTargets(double daily, double weekly, double monthly)
{
    m_dailyProfitTarget = daily;
    m_weeklyProfitTarget = weekly;
    m_monthlyProfitTarget = monthly;
}

//+------------------------------------------------------------------+
//| Check if daily target is reached                                |
//+------------------------------------------------------------------+
bool CProfitOptimizer::IsDailyTargetReached()
{
    return m_currentDailyProfit >= m_dailyProfitTarget;
}

//+------------------------------------------------------------------+
//| Check if weekly target is reached                               |
//+------------------------------------------------------------------+
bool CProfitOptimizer::IsWeeklyTargetReached()
{
    return m_currentWeeklyProfit >= m_weeklyProfitTarget;
}

//+------------------------------------------------------------------+
//| Check if monthly target is reached                              |
//+------------------------------------------------------------------+
bool CProfitOptimizer::IsMonthlyTargetReached()
{
    return m_currentMonthlyProfit >= m_monthlyProfitTarget;
}

//+------------------------------------------------------------------+
//| Update profit targets                                            |
//+------------------------------------------------------------------+
void CProfitOptimizer::UpdateProfitTargets()
{
    //--- This would typically update current profit values
    //--- Implementation depends on specific requirements
}

//+------------------------------------------------------------------+
//| Update trade statistics                                          |
//+------------------------------------------------------------------+
void CProfitOptimizer::UpdateTradeStats(double profit)
{
    m_totalTrades++;
    
    if(profit > 0)
    {
        m_winningTrades++;
        m_totalProfit += profit;
        if(profit > m_largestWin)
            m_largestWin = profit;
    }
    else if(profit < 0)
    {
        m_losingTrades++;
        m_totalLoss += MathAbs(profit);
        if(MathAbs(profit) > m_largestLoss)
            m_largestLoss = MathAbs(profit);
    }
    
    //--- Calculate win rate and profit factor
    if(m_totalTrades > 0)
    {
        m_winRate = (double)m_winningTrades / m_totalTrades * 100.0;
    }
    
    if(m_totalLoss > 0)
    {
        m_profitFactor = m_totalProfit / m_totalLoss;
    }
}

//+------------------------------------------------------------------+
//| Get win rate                                                     |
//+------------------------------------------------------------------+
double CProfitOptimizer::GetWinRate()
{
    return m_winRate;
}

//+------------------------------------------------------------------+
//| Get profit factor                                                |
//+------------------------------------------------------------------+
double CProfitOptimizer::GetProfitFactor()
{
    return m_profitFactor;
}

//+------------------------------------------------------------------+
//| Get largest win                                                  |
//+------------------------------------------------------------------+
double CProfitOptimizer::GetLargestWin()
{
    return m_largestWin;
}

//+------------------------------------------------------------------+
//| Get largest loss                                                 |
//+------------------------------------------------------------------+
double CProfitOptimizer::GetLargestLoss()
{
    return m_largestLoss;
}

//+------------------------------------------------------------------+
//| Get total profit                                                 |
//+------------------------------------------------------------------+
double CProfitOptimizer::GetTotalProfit()
{
    return m_totalProfit;
}

//+------------------------------------------------------------------+
//| Get total loss                                                   |
//+------------------------------------------------------------------+
double CProfitOptimizer::GetTotalLoss()
{
    return m_totalLoss;
}

//+------------------------------------------------------------------+
//| Analyze market conditions                                        |
//+------------------------------------------------------------------+
void CProfitOptimizer::AnalyzeMarket()
{
    //--- Calculate market volatility using ATR
    double atr[];
    if(CopyBuffer(m_atrHandle, 0, 0, 20, atr) >= 20)
    {
        double atrSum = 0;
        for(int i = 0; i < 20; i++)
        {
            atrSum += atr[i];
        }
        m_marketVolatility = atrSum / 20.0;
    }
    
    //--- Calculate trend strength using moving averages
    int maHandle = iMA(_Symbol, m_analysisTimeframe, 20, 0, MODE_EMA, PRICE_CLOSE);
    if(maHandle != INVALID_HANDLE)
    {
        double ma[];
        if(CopyBuffer(maHandle, 0, 0, 2, ma) >= 2)
        {
            double priceChange = MathAbs(ma[0] - ma[1]);
            m_trendStrength = priceChange / _Point;
        }
        IndicatorRelease(maHandle);
    }
}

//+------------------------------------------------------------------+
//| Get market volatility                                            |
//+------------------------------------------------------------------+
double CProfitOptimizer::GetMarketVolatility()
{
    return m_marketVolatility;
}

//+------------------------------------------------------------------+
//| Get trend strength                                               |
//+------------------------------------------------------------------+
double CProfitOptimizer::GetTrendStrength()
{
    return m_trendStrength;
}

//+------------------------------------------------------------------+
//| Check if market is favorable                                    |
//+------------------------------------------------------------------+
bool CProfitOptimizer::IsMarketFavorable()
{
    //--- Market is favorable if volatility is moderate and trend is strong
    return m_marketVolatility > 10 && m_marketVolatility < 50 && m_trendStrength > 5;
}

//+------------------------------------------------------------------+
//| Manage all positions                                             |
//+------------------------------------------------------------------+
void CProfitOptimizer::ManageAllPositions()
{
    for(int i = 0; i < PositionsTotal(); i++)
    {
        CPositionInfo posInfo;
        if(posInfo.SelectByIndex(i))
        {
            if(posInfo.Symbol() == _Symbol)
            {
                OptimizePosition(posInfo.Ticket());
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Check if position should be closed                              |
//+------------------------------------------------------------------+
bool CProfitOptimizer::ShouldClosePosition(ulong ticket)
{
    //--- Close position if profit targets are reached
    if(IsDailyTargetReached() || IsWeeklyTargetReached() || IsMonthlyTargetReached())
        return true;
    
    //--- Close position if market becomes unfavorable
    if(!IsMarketFavorable())
        return true;
    
    return false;
}

//+------------------------------------------------------------------+
//| Optimize individual position                                     |
//+------------------------------------------------------------------+
void CProfitOptimizer::OptimizePosition(ulong ticket)
{
    //--- Apply all optimization techniques
    UpdateTrailingStop(ticket);
    UpdateBreakEven(ticket);
    UpdatePartialClose(ticket);
    UpdateTakeProfit(ticket);
    
    //--- Check if position should be closed
    if(ShouldClosePosition(ticket))
    {
        CTrade trade;
        CPositionInfo posInfo;
        if(posInfo.SelectByTicket(ticket))
        {
            trade.SetExpertMagicNumber(posInfo.Magic());
            trade.PositionClose(ticket);
        }
    }
}