//+------------------------------------------------------------------+
//|                                                RiskManager.mq5 |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property description "Advanced Risk Management System for Consistent Profits"

//--- Include necessary libraries
#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\OrderInfo.mqh>

//+------------------------------------------------------------------+
//| Risk Management Class                                            |
//+------------------------------------------------------------------+
class CRiskManager
{
private:
    double            m_accountBalance;
    double            m_accountEquity;
    double            m_dailyLoss;
    double            m_dailyProfit;
    double            m_weeklyLoss;
    double            m_weeklyProfit;
    double            m_monthlyLoss;
    double            m_monthlyProfit;
    int               m_maxDailyTrades;
    int               m_dailyTradeCount;
    int               m_maxConsecutiveLosses;
    int               m_consecutiveLosses;
    double            m_maxDrawdownPercent;
    double            m_currentDrawdown;
    double            m_peakBalance;
    datetime          m_lastResetTime;
    
public:
    //--- Constructor
    CRiskManager();
    
    //--- Destructor
    ~CRiskManager();
    
    //--- Initialization
    bool              Initialize();
    
    //--- Risk calculation methods
    double            CalculatePositionSize(double riskPercent, double stopLossPoints);
    double            CalculateMaxLotSize();
    bool              IsRiskAcceptable(double lotSize, double stopLossPoints);
    bool              IsDailyLossLimitReached();
    bool              IsDailyProfitTargetReached();
    bool              IsDrawdownLimitReached();
    bool              IsMaxTradesReached();
    bool              IsConsecutiveLossLimitReached();
    
    //--- Position management
    bool              CanOpenPosition();
    bool              ShouldCloseAllPositions();
    void              UpdatePositionStats(double profit);
    void              ResetDailyStats();
    void              ResetWeeklyStats();
    void              ResetMonthlyStats();
    
    //--- Account monitoring
    void              UpdateAccountInfo();
    double            GetAccountRisk();
    double            GetCurrentDrawdown();
    double            GetDailyPnL();
    double            GetWeeklyPnL();
    double            GetMonthlyPnL();
    
    //--- Risk parameters
    void              SetMaxDailyLoss(double percent);
    void              SetMaxDailyProfit(double percent);
    void              SetMaxDrawdown(double percent);
    void              SetMaxDailyTrades(int count);
    void              SetMaxConsecutiveLosses(int count);
    
    //--- Getters
    double            GetAccountBalance() { return m_accountBalance; }
    double            GetAccountEquity() { return m_accountEquity; }
    int               GetDailyTradeCount() { return m_dailyTradeCount; }
    int               GetConsecutiveLosses() { return m_consecutiveLosses; }
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CRiskManager::CRiskManager()
{
    m_accountBalance = 0;
    m_accountEquity = 0;
    m_dailyLoss = 0;
    m_dailyProfit = 0;
    m_weeklyLoss = 0;
    m_weeklyProfit = 0;
    m_monthlyLoss = 0;
    m_monthlyProfit = 0;
    m_maxDailyTrades = 10;
    m_dailyTradeCount = 0;
    m_maxConsecutiveLosses = 5;
    m_consecutiveLosses = 0;
    m_maxDrawdownPercent = 10.0;
    m_currentDrawdown = 0;
    m_peakBalance = 0;
    m_lastResetTime = 0;
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CRiskManager::~CRiskManager()
{
}

//+------------------------------------------------------------------+
//| Initialize risk manager                                          |
//+------------------------------------------------------------------+
bool CRiskManager::Initialize()
{
    m_accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    m_accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    m_peakBalance = m_accountBalance;
    m_lastResetTime = TimeCurrent();
    
    Print("Risk Manager initialized. Account Balance: ", m_accountBalance);
    return true;
}

//+------------------------------------------------------------------+
//| Calculate position size based on risk                           |
//+------------------------------------------------------------------+
double CRiskManager::CalculatePositionSize(double riskPercent, double stopLossPoints)
{
    if(stopLossPoints <= 0) return 0;
    
    double riskAmount = m_accountBalance * riskPercent / 100.0;
    double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    double tickSize = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
    
    double lotSize = riskAmount / (stopLossPoints * _Point / tickSize * tickValue);
    
    //--- Normalize lot size
    double minLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
    double maxLot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
    double lotStep = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
    
    lotSize = MathMax(minLot, MathMin(maxLot, lotSize));
    lotSize = MathRound(lotSize / lotStep) * lotStep;
    
    return lotSize;
}

//+------------------------------------------------------------------+
//| Calculate maximum lot size allowed                               |
//+------------------------------------------------------------------+
double CRiskManager::CalculateMaxLotSize()
{
    double maxRisk = 2.0; // Maximum 2% risk per trade
    double maxStopLoss = 100; // Maximum 100 points stop loss
    
    return CalculatePositionSize(maxRisk, maxStopLoss);
}

//+------------------------------------------------------------------+
//| Check if risk is acceptable                                     |
//+------------------------------------------------------------------+
bool CRiskManager::IsRiskAcceptable(double lotSize, double stopLossPoints)
{
    //--- Check if position size is within limits
    double maxLotSize = CalculateMaxLotSize();
    if(lotSize > maxLotSize) return false;
    
    //--- Check if stop loss is reasonable
    if(stopLossPoints > 200) return false; // Maximum 200 points stop loss
    
    //--- Check daily loss limit
    if(IsDailyLossLimitReached()) return false;
    
    //--- Check drawdown limit
    if(IsDrawdownLimitReached()) return false;
    
    //--- Check consecutive losses
    if(IsConsecutiveLossLimitReached()) return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Check if daily loss limit is reached                            |
//+------------------------------------------------------------------+
bool CRiskManager::IsDailyLossLimitReached()
{
    double maxDailyLoss = m_accountBalance * 5.0 / 100.0; // 5% daily loss limit
    return m_dailyLoss >= maxDailyLoss;
}

//+------------------------------------------------------------------+
//| Check if daily profit target is reached                         |
//+------------------------------------------------------------------+
bool CRiskManager::IsDailyProfitTargetReached()
{
    double dailyProfitTarget = m_accountBalance * 10.0 / 100.0; // 10% daily profit target
    return m_dailyProfit >= dailyProfitTarget;
}

//+------------------------------------------------------------------+
//| Check if drawdown limit is reached                              |
//+------------------------------------------------------------------+
bool CRiskManager::IsDrawdownLimitReached()
{
    return m_currentDrawdown >= m_maxDrawdownPercent;
}

//+------------------------------------------------------------------+
//| Check if maximum trades reached                                 |
//+------------------------------------------------------------------+
bool CRiskManager::IsMaxTradesReached()
{
    return m_dailyTradeCount >= m_maxDailyTrades;
}

//+------------------------------------------------------------------+
//| Check if consecutive loss limit reached                          |
//+------------------------------------------------------------------+
bool CRiskManager::IsConsecutiveLossLimitReached()
{
    return m_consecutiveLosses >= m_maxConsecutiveLosses;
}

//+------------------------------------------------------------------+
//| Check if position can be opened                                 |
//+------------------------------------------------------------------+
bool CRiskManager::CanOpenPosition()
{
    if(IsDailyLossLimitReached()) return false;
    if(IsDrawdownLimitReached()) return false;
    if(IsMaxTradesReached()) return false;
    if(IsConsecutiveLossLimitReached()) return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Check if all positions should be closed                         |
//+------------------------------------------------------------------+
bool CRiskManager::ShouldCloseAllPositions()
{
    if(IsDailyLossLimitReached()) return true;
    if(IsDrawdownLimitReached()) return true;
    if(IsConsecutiveLossLimitReached()) return true;
    
    return false;
}

//+------------------------------------------------------------------+
//| Update position statistics                                       |
//+------------------------------------------------------------------+
void CRiskManager::UpdatePositionStats(double profit)
{
    m_dailyTradeCount++;
    
    if(profit > 0)
    {
        m_dailyProfit += profit;
        m_consecutiveLosses = 0; // Reset consecutive losses
    }
    else if(profit < 0)
    {
        m_dailyLoss += MathAbs(profit);
        m_consecutiveLosses++;
    }
    
    //--- Update account info
    UpdateAccountInfo();
}

//+------------------------------------------------------------------+
//| Reset daily statistics                                           |
//+------------------------------------------------------------------+
void CRiskManager::ResetDailyStats()
{
    MqlDateTime timeStruct;
    TimeToStruct(TimeCurrent(), timeStruct);
    
    static int lastDay = -1;
    if(lastDay != timeStruct.day)
    {
        m_dailyLoss = 0;
        m_dailyProfit = 0;
        m_dailyTradeCount = 0;
        lastDay = timeStruct.day;
    }
}

//+------------------------------------------------------------------+
//| Reset weekly statistics                                          |
//+------------------------------------------------------------------+
void CRiskManager::ResetWeeklyStats()
{
    MqlDateTime timeStruct;
    TimeToStruct(TimeCurrent(), timeStruct);
    
    static int lastWeek = -1;
    int currentWeek = timeStruct.day_of_year / 7;
    
    if(lastWeek != currentWeek)
    {
        m_weeklyLoss = 0;
        m_weeklyProfit = 0;
        lastWeek = currentWeek;
    }
}

//+------------------------------------------------------------------+
//| Reset monthly statistics                                         |
//+------------------------------------------------------------------+
void CRiskManager::ResetMonthlyStats()
{
    MqlDateTime timeStruct;
    TimeToStruct(TimeCurrent(), timeStruct);
    
    static int lastMonth = -1;
    if(lastMonth != timeStruct.mon)
    {
        m_monthlyLoss = 0;
        m_monthlyProfit = 0;
        lastMonth = timeStruct.mon;
    }
}

//+------------------------------------------------------------------+
//| Update account information                                       |
//+------------------------------------------------------------------+
void CRiskManager::UpdateAccountInfo()
{
    m_accountBalance = AccountInfoDouble(ACCOUNT_BALANCE);
    m_accountEquity = AccountInfoDouble(ACCOUNT_EQUITY);
    
    //--- Update peak balance
    if(m_accountBalance > m_peakBalance)
        m_peakBalance = m_accountBalance;
    
    //--- Calculate current drawdown
    m_currentDrawdown = (m_peakBalance - m_accountEquity) / m_peakBalance * 100.0;
    
    //--- Reset statistics if needed
    ResetDailyStats();
    ResetWeeklyStats();
    ResetMonthlyStats();
}

//+------------------------------------------------------------------+
//| Get account risk percentage                                      |
//+------------------------------------------------------------------+
double CRiskManager::GetAccountRisk()
{
    return m_currentDrawdown;
}

//+------------------------------------------------------------------+
//| Get current drawdown                                             |
//+------------------------------------------------------------------+
double CRiskManager::GetCurrentDrawdown()
{
    return m_currentDrawdown;
}

//+------------------------------------------------------------------+
//| Get daily P&L                                                    |
//+------------------------------------------------------------------+
double CRiskManager::GetDailyPnL()
{
    return m_dailyProfit - m_dailyLoss;
}

//+------------------------------------------------------------------+
//| Get weekly P&L                                                   |
//+------------------------------------------------------------------+
double CRiskManager::GetWeeklyPnL()
{
    return m_weeklyProfit - m_weeklyLoss;
}

//+------------------------------------------------------------------+
//| Get monthly P&L                                                  |
//+------------------------------------------------------------------+
double CRiskManager::GetMonthlyPnL()
{
    return m_monthlyProfit - m_monthlyLoss;
}

//+------------------------------------------------------------------+
//| Set maximum daily loss                                           |
//+------------------------------------------------------------------+
void CRiskManager::SetMaxDailyLoss(double percent)
{
    m_maxDrawdownPercent = percent;
}

//+------------------------------------------------------------------+
//| Set maximum daily profit                                         |
//+------------------------------------------------------------------+
void CRiskManager::SetMaxDailyProfit(double percent)
{
    // Implementation for daily profit target
}

//+------------------------------------------------------------------+
//| Set maximum drawdown                                             |
//+------------------------------------------------------------------+
void CRiskManager::SetMaxDrawdown(double percent)
{
    m_maxDrawdownPercent = percent;
}

//+------------------------------------------------------------------+
//| Set maximum daily trades                                          |
//+------------------------------------------------------------------+
void CRiskManager::SetMaxDailyTrades(int count)
{
    m_maxDailyTrades = count;
}

//+------------------------------------------------------------------+
//| Set maximum consecutive losses                                   |
//+------------------------------------------------------------------+
void CRiskManager::SetMaxConsecutiveLosses(int count)
{
    m_maxConsecutiveLosses = count;
}