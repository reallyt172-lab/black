//+------------------------------------------------------------------+
//|                                         PerformanceTracker.mqh |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"

#include <Trade\AccountInfo.mqh>
#include <Trade\HistoryOrderInfo.mqh>
#include <Trade\HistoryDealInfo.mqh>

//+------------------------------------------------------------------+
//| Performance Statistics Structure                                 |
//+------------------------------------------------------------------+
struct PerformanceStats {
    // Basic statistics
    int               total_trades;
    int               winning_trades;
    int               losing_trades;
    double            total_profit;
    double            total_loss;
    double            net_profit;
    double            gross_profit;
    double            gross_loss;
    
    // Ratios and percentages
    double            win_rate;
    double            loss_rate;
    double            profit_factor;
    double            recovery_factor;
    double            payoff_ratio;
    double            expected_payoff;
    
    // Risk metrics
    double            max_drawdown;
    double            max_drawdown_percent;
    double            current_drawdown;
    double            current_drawdown_percent;
    double            max_consecutive_wins;
    double            max_consecutive_losses;
    double            current_consecutive_wins;
    double            current_consecutive_losses;
    
    // Advanced metrics
    double            sharpe_ratio;
    double            sortino_ratio;
    double            calmar_ratio;
    double            var_95;          // Value at Risk 95%
    double            cvar_95;         // Conditional Value at Risk 95%
    double            ulcer_index;
    double            sterling_ratio;
    
    // Time-based metrics
    double            avg_trade_duration;
    double            avg_winning_trade_duration;
    double            avg_losing_trade_duration;
    double            trades_per_day;
    double            trades_per_week;
    double            trades_per_month;
    
    // Size metrics
    double            avg_win;
    double            avg_loss;
    double            largest_win;
    double            largest_loss;
    double            avg_trade;
    
    // Equity curve metrics
    double            peak_balance;
    double            valley_balance;
    double            equity_peak;
    double            equity_valley;
    datetime          last_update_time;
    
    // Monthly/Weekly performance
    double            monthly_returns[12];
    double            weekly_returns[53];
    double            daily_returns[366];
    
    // Risk-adjusted returns
    double            return_on_account;
    double            return_on_equity;
    double            annual_return;
    double            volatility;
    double            downside_deviation;
};

//+------------------------------------------------------------------+
//| Performance Tracker Class                                       |
//+------------------------------------------------------------------+
class CPerformanceTracker
{
private:
    CAccountInfo      m_account;
    CHistoryOrderInfo m_history_order;
    CHistoryDealInfo  m_history_deal;
    
    PerformanceStats  m_stats;
    
    // Arrays for calculations
    double            m_daily_returns[];
    double            m_equity_curve[];
    double            m_drawdown_curve[];
    datetime          m_trade_times[];
    double            m_trade_profits[];
    bool              m_trade_results[];
    
    // Tracking variables
    double            m_initial_balance;
    double            m_peak_balance;
    double            m_valley_balance;
    datetime          m_start_time;
    datetime          m_last_calculation_time;
    
    // Risk-free rate for Sharpe ratio (annual)
    double            m_risk_free_rate;
    
    // Performance optimization
    bool              m_auto_update;
    int               m_update_frequency; // in seconds
    
public:
    //--- Constructor/Destructor
    CPerformanceTracker();
    ~CPerformanceTracker();
    
    //--- Initialization
    bool              Initialize(double initial_balance = 0, double risk_free_rate = 0.02);
    void              SetAutoUpdate(bool auto_update, int frequency_seconds = 60);
    
    //--- Main calculation methods
    void              UpdatePerformance();
    void              CalculateAllMetrics();
    void              CalculateBasicStats();
    void              CalculateAdvancedMetrics();
    void              CalculateRiskMetrics();
    void              CalculateTimeBasedMetrics();
    
    //--- Specific metric calculations
    double            CalculateSharpeRatio();
    double            CalculateSortinoRatio();
    double            CalculateCalmarRatio();
    double            CalculateUlcerIndex();
    double            CalculateVaR(double confidence_level = 0.95);
    double            CalculateCVaR(double confidence_level = 0.95);
    double            CalculateMaxDrawdown();
    double            CalculateVolatility();
    double            CalculateDownsideDeviation();
    
    //--- Equity curve analysis
    void              UpdateEquityCurve();
    void              CalculateDrawdownCurve();
    double            GetCurrentDrawdown();
    double            GetCurrentDrawdownPercent();
    
    //--- Trade analysis
    void              AnalyzeClosedTrades();
    void              UpdateTradeSequence(double profit, bool is_win);
    void              CalculateConsecutiveStats();
    
    //--- Time-based analysis
    void              UpdateDailyReturns();
    void              UpdateMonthlyReturns();
    void              UpdateWeeklyReturns();
    double            CalculateAnnualReturn();
    
    //--- Reporting methods
    string            GeneratePerformanceReport();
    string            GenerateDetailedReport();
    string            GenerateRiskReport();
    string            GenerateMonthlyReport();
    void              SaveReportToFile(string filename, string report);
    
    //--- Export methods
    bool              ExportToCSV(string filename);
    bool              ExportEquityCurve(string filename);
    bool              ExportDrawdownCurve(string filename);
    
    //--- Getters for individual metrics
    PerformanceStats  GetStats() { return m_stats; }
    double            GetWinRate() { return m_stats.win_rate; }
    double            GetProfitFactor() { return m_stats.profit_factor; }
    double            GetMaxDrawdown() { return m_stats.max_drawdown; }
    double            GetSharpeRatio() { return m_stats.sharpe_ratio; }
    double            GetNetProfit() { return m_stats.net_profit; }
    int               GetTotalTrades() { return m_stats.total_trades; }
    
    //--- Utility methods
    void              Reset();
    void              SetRiskFreeRate(double rate) { m_risk_free_rate = rate; }
    bool              IsNewDay();
    bool              IsNewWeek();
    bool              IsNewMonth();
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CPerformanceTracker::CPerformanceTracker()
{
    ZeroMemory(m_stats);
    m_initial_balance = 0;
    m_peak_balance = 0;
    m_valley_balance = 0;
    m_start_time = TimeCurrent();
    m_last_calculation_time = 0;
    m_risk_free_rate = 0.02; // 2% annual risk-free rate
    m_auto_update = true;
    m_update_frequency = 60; // Update every minute
    
    // Initialize arrays
    ArrayResize(m_daily_returns, 366);
    ArrayResize(m_equity_curve, 10000);
    ArrayResize(m_drawdown_curve, 10000);
    ArrayResize(m_trade_times, 10000);
    ArrayResize(m_trade_profits, 10000);
    ArrayResize(m_trade_results, 10000);
    
    ArrayInitialize(m_stats.monthly_returns, 0);
    ArrayInitialize(m_stats.weekly_returns, 0);
    ArrayInitialize(m_stats.daily_returns, 0);
}

//+------------------------------------------------------------------+
//| Destructor                                                       |
//+------------------------------------------------------------------+
CPerformanceTracker::~CPerformanceTracker()
{
    // Cleanup if needed
}

//+------------------------------------------------------------------+
//| Initialize performance tracker                                   |
//+------------------------------------------------------------------+
bool CPerformanceTracker::Initialize(double initial_balance = 0, double risk_free_rate = 0.02)
{
    m_initial_balance = (initial_balance > 0) ? initial_balance : m_account.Balance();
    m_peak_balance = m_initial_balance;
    m_valley_balance = m_initial_balance;
    m_risk_free_rate = risk_free_rate;
    m_start_time = TimeCurrent();
    
    // Initialize stats
    ZeroMemory(m_stats);
    m_stats.peak_balance = m_initial_balance;
    m_stats.valley_balance = m_initial_balance;
    m_stats.equity_peak = m_initial_balance;
    m_stats.equity_valley = m_initial_balance;
    m_stats.last_update_time = TimeCurrent();
    
    Print("Performance Tracker initialized with balance: ", m_initial_balance);
    return true;
}

//+------------------------------------------------------------------+
//| Set auto update parameters                                       |
//+------------------------------------------------------------------+
void CPerformanceTracker::SetAutoUpdate(bool auto_update, int frequency_seconds = 60)
{
    m_auto_update = auto_update;
    m_update_frequency = frequency_seconds;
}

//+------------------------------------------------------------------+
//| Update performance metrics                                       |
//+------------------------------------------------------------------+
void CPerformanceTracker::UpdatePerformance()
{
    // Check if update is needed
    if(m_auto_update) {
        datetime current_time = TimeCurrent();
        if(current_time - m_last_calculation_time < m_update_frequency) {
            return;
        }
        m_last_calculation_time = current_time;
    }
    
    // Update all metrics
    CalculateAllMetrics();
    UpdateEquityCurve();
    UpdateDailyReturns();
    
    m_stats.last_update_time = TimeCurrent();
}

//+------------------------------------------------------------------+
//| Calculate all performance metrics                               |
//+------------------------------------------------------------------+
void CPerformanceTracker::CalculateAllMetrics()
{
    CalculateBasicStats();
    CalculateAdvancedMetrics();
    CalculateRiskMetrics();
    CalculateTimeBasedMetrics();
}

//+------------------------------------------------------------------+
//| Calculate basic statistics                                       |
//+------------------------------------------------------------------+
void CPerformanceTracker::CalculateBasicStats()
{
    AnalyzeClosedTrades();
    
    // Calculate ratios
    if(m_stats.total_trades > 0) {
        m_stats.win_rate = (double)m_stats.winning_trades / m_stats.total_trades * 100.0;
        m_stats.loss_rate = (double)m_stats.losing_trades / m_stats.total_trades * 100.0;
    }
    
    if(m_stats.losing_trades > 0) {
        m_stats.avg_loss = m_stats.total_loss / m_stats.losing_trades;
    }
    
    if(m_stats.winning_trades > 0) {
        m_stats.avg_win = m_stats.total_profit / m_stats.winning_trades;
    }
    
    if(m_stats.total_trades > 0) {
        m_stats.avg_trade = m_stats.net_profit / m_stats.total_trades;
    }
    
    // Profit factor
    if(MathAbs(m_stats.gross_loss) > 0) {
        m_stats.profit_factor = m_stats.gross_profit / MathAbs(m_stats.gross_loss);
    }
    
    // Payoff ratio
    if(MathAbs(m_stats.avg_loss) > 0) {
        m_stats.payoff_ratio = m_stats.avg_win / MathAbs(m_stats.avg_loss);
    }
    
    // Expected payoff
    m_stats.expected_payoff = (m_stats.win_rate / 100.0) * m_stats.avg_win + 
                             (m_stats.loss_rate / 100.0) * m_stats.avg_loss;
    
    // Recovery factor
    if(m_stats.max_drawdown > 0) {
        m_stats.recovery_factor = m_stats.net_profit / m_stats.max_drawdown;
    }
    
    // Update current balance metrics
    double current_balance = m_account.Balance();
    double current_equity = m_account.Equity();
    
    if(current_balance > m_stats.peak_balance) {
        m_stats.peak_balance = current_balance;
    }
    
    if(current_equity > m_stats.equity_peak) {
        m_stats.equity_peak = current_equity;
    }
    
    if(current_balance < m_stats.valley_balance) {
        m_stats.valley_balance = current_balance;
    }
    
    if(current_equity < m_stats.equity_valley) {
        m_stats.equity_valley = current_equity;
    }
    
    // Net profit
    m_stats.net_profit = current_balance - m_initial_balance;
    
    // Return on account
    if(m_initial_balance > 0) {
        m_stats.return_on_account = (m_stats.net_profit / m_initial_balance) * 100.0;
    }
    
    // Return on equity
    if(m_initial_balance > 0) {
        m_stats.return_on_equity = ((current_equity - m_initial_balance) / m_initial_balance) * 100.0;
    }
}

//+------------------------------------------------------------------+
//| Calculate advanced metrics                                       |
//+------------------------------------------------------------------+
void CPerformanceTracker::CalculateAdvancedMetrics()
{
    m_stats.sharpe_ratio = CalculateSharpeRatio();
    m_stats.sortino_ratio = CalculateSortinoRatio();
    m_stats.calmar_ratio = CalculateCalmarRatio();
    m_stats.ulcer_index = CalculateUlcerIndex();
    m_stats.var_95 = CalculateVaR(0.95);
    m_stats.cvar_95 = CalculateCVaR(0.95);
    m_stats.annual_return = CalculateAnnualReturn();
    m_stats.volatility = CalculateVolatility();
    m_stats.downside_deviation = CalculateDownsideDeviation();
    
    // Sterling ratio
    if(m_stats.max_drawdown > 0) {
        m_stats.sterling_ratio = m_stats.annual_return / m_stats.max_drawdown;
    }
}

//+------------------------------------------------------------------+
//| Calculate risk metrics                                           |
//+------------------------------------------------------------------+
void CPerformanceTracker::CalculateRiskMetrics()
{
    m_stats.max_drawdown = CalculateMaxDrawdown();
    m_stats.current_drawdown = GetCurrentDrawdown();
    m_stats.current_drawdown_percent = GetCurrentDrawdownPercent();
    
    if(m_initial_balance > 0) {
        m_stats.max_drawdown_percent = (m_stats.max_drawdown / m_initial_balance) * 100.0;
    }
    
    CalculateConsecutiveStats();
}

//+------------------------------------------------------------------+
//| Calculate time-based metrics                                     |
//+------------------------------------------------------------------+
void CPerformanceTracker::CalculateTimeBasedMetrics()
{
    datetime current_time = TimeCurrent();
    double days_elapsed = (double)(current_time - m_start_time) / (24 * 3600);
    double weeks_elapsed = days_elapsed / 7.0;
    double months_elapsed = days_elapsed / 30.0;
    
    if(days_elapsed > 0) {
        m_stats.trades_per_day = (double)m_stats.total_trades / days_elapsed;
    }
    
    if(weeks_elapsed > 0) {
        m_stats.trades_per_week = (double)m_stats.total_trades / weeks_elapsed;
    }
    
    if(months_elapsed > 0) {
        m_stats.trades_per_month = (double)m_stats.total_trades / months_elapsed;
    }
    
    UpdateMonthlyReturns();
    UpdateWeeklyReturns();
}

//+------------------------------------------------------------------+
//| Calculate Sharpe Ratio                                           |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateSharpeRatio()
{
    double annual_return = CalculateAnnualReturn();
    double volatility = CalculateVolatility();
    
    if(volatility > 0) {
        return (annual_return - m_risk_free_rate * 100.0) / volatility;
    }
    
    return 0;
}

//+------------------------------------------------------------------+
//| Calculate Sortino Ratio                                          |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateSortinoRatio()
{
    double annual_return = CalculateAnnualReturn();
    double downside_deviation = CalculateDownsideDeviation();
    
    if(downside_deviation > 0) {
        return (annual_return - m_risk_free_rate * 100.0) / downside_deviation;
    }
    
    return 0;
}

//+------------------------------------------------------------------+
//| Calculate Calmar Ratio                                           |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateCalmarRatio()
{
    double annual_return = CalculateAnnualReturn();
    
    if(m_stats.max_drawdown_percent > 0) {
        return annual_return / m_stats.max_drawdown_percent;
    }
    
    return 0;
}

//+------------------------------------------------------------------+
//| Calculate Ulcer Index                                            |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateUlcerIndex()
{
    int size = ArraySize(m_drawdown_curve);
    if(size < 2) return 0;
    
    double sum_squared_drawdowns = 0;
    int count = 0;
    
    for(int i = 0; i < size && i < 1000; i++) {
        if(m_drawdown_curve[i] > 0) {
            sum_squared_drawdowns += m_drawdown_curve[i] * m_drawdown_curve[i];
            count++;
        }
    }
    
    if(count > 0) {
        return MathSqrt(sum_squared_drawdowns / count);
    }
    
    return 0;
}

//+------------------------------------------------------------------+
//| Calculate Value at Risk (VaR)                                   |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateVaR(double confidence_level = 0.95)
{
    int size = ArraySize(m_daily_returns);
    if(size < 10) return 0;
    
    // Create a copy for sorting
    double returns[];
    ArrayResize(returns, size);
    ArrayCopy(returns, m_daily_returns);
    
    // Sort returns
    ArraySort(returns);
    
    // Find VaR at confidence level
    int index = (int)((1.0 - confidence_level) * size);
    if(index >= 0 && index < size) {
        return MathAbs(returns[index]);
    }
    
    return 0;
}

//+------------------------------------------------------------------+
//| Calculate Conditional Value at Risk (CVaR)                      |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateCVaR(double confidence_level = 0.95)
{
    int size = ArraySize(m_daily_returns);
    if(size < 10) return 0;
    
    // Create a copy for sorting
    double returns[];
    ArrayResize(returns, size);
    ArrayCopy(returns, m_daily_returns);
    
    // Sort returns
    ArraySort(returns);
    
    // Calculate average of worst returns
    int cutoff_index = (int)((1.0 - confidence_level) * size);
    double sum = 0;
    int count = 0;
    
    for(int i = 0; i < cutoff_index && i < size; i++) {
        sum += returns[i];
        count++;
    }
    
    if(count > 0) {
        return MathAbs(sum / count);
    }
    
    return 0;
}

//+------------------------------------------------------------------+
//| Calculate maximum drawdown                                       |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateMaxDrawdown()
{
    double max_dd = 0;
    double peak = m_initial_balance;
    
    // Use account history
    HistorySelect(m_start_time, TimeCurrent());
    int total_deals = HistoryDealsTotal();
    
    double running_balance = m_initial_balance;
    
    for(int i = 0; i < total_deals; i++) {
        ulong ticket = HistoryDealGetTicket(i);
        if(ticket > 0) {
            if(m_history_deal.SelectByIndex(i)) {
                double profit = m_history_deal.Profit() + m_history_deal.Swap() + m_history_deal.Commission();
                running_balance += profit;
                
                if(running_balance > peak) {
                    peak = running_balance;
                }
                
                double current_dd = peak - running_balance;
                if(current_dd > max_dd) {
                    max_dd = current_dd;
                }
            }
        }
    }
    
    return max_dd;
}

//+------------------------------------------------------------------+
//| Calculate volatility                                             |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateVolatility()
{
    int size = ArraySize(m_daily_returns);
    if(size < 2) return 0;
    
    // Calculate mean
    double sum = 0;
    int count = 0;
    
    for(int i = 0; i < size; i++) {
        if(m_daily_returns[i] != 0) {
            sum += m_daily_returns[i];
            count++;
        }
    }
    
    if(count < 2) return 0;
    
    double mean = sum / count;
    
    // Calculate variance
    double variance_sum = 0;
    for(int i = 0; i < size; i++) {
        if(m_daily_returns[i] != 0) {
            double diff = m_daily_returns[i] - mean;
            variance_sum += diff * diff;
        }
    }
    
    double variance = variance_sum / (count - 1);
    double daily_volatility = MathSqrt(variance);
    
    // Annualize volatility (assuming 252 trading days)
    return daily_volatility * MathSqrt(252);
}

//+------------------------------------------------------------------+
//| Calculate downside deviation                                     |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateDownsideDeviation()
{
    int size = ArraySize(m_daily_returns);
    if(size < 2) return 0;
    
    double target_return = m_risk_free_rate / 252.0; // Daily risk-free rate
    double sum_negative_variance = 0;
    int count = 0;
    
    for(int i = 0; i < size; i++) {
        if(m_daily_returns[i] != 0) {
            double excess_return = m_daily_returns[i] - target_return;
            if(excess_return < 0) {
                sum_negative_variance += excess_return * excess_return;
            }
            count++;
        }
    }
    
    if(count < 2) return 0;
    
    double downside_variance = sum_negative_variance / (count - 1);
    double daily_downside_deviation = MathSqrt(downside_variance);
    
    // Annualize
    return daily_downside_deviation * MathSqrt(252);
}

//+------------------------------------------------------------------+
//| Analyze closed trades                                            |
//+------------------------------------------------------------------+
void CPerformanceTracker::AnalyzeClosedTrades()
{
    // Reset counters
    m_stats.total_trades = 0;
    m_stats.winning_trades = 0;
    m_stats.losing_trades = 0;
    m_stats.gross_profit = 0;
    m_stats.gross_loss = 0;
    m_stats.largest_win = 0;
    m_stats.largest_loss = 0;
    
    // Analyze history
    HistorySelect(m_start_time, TimeCurrent());
    int total_deals = HistoryDealsTotal();
    
    for(int i = 0; i < total_deals; i++) {
        if(m_history_deal.SelectByIndex(i)) {
            if(m_history_deal.Entry() == DEAL_ENTRY_OUT) { // Closing deal
                double profit = m_history_deal.Profit() + m_history_deal.Swap() + m_history_deal.Commission();
                
                m_stats.total_trades++;
                
                if(profit > 0) {
                    m_stats.winning_trades++;
                    m_stats.gross_profit += profit;
                    if(profit > m_stats.largest_win) {
                        m_stats.largest_win = profit;
                    }
                } else if(profit < 0) {
                    m_stats.losing_trades++;
                    m_stats.gross_loss += profit;
                    if(profit < m_stats.largest_loss) {
                        m_stats.largest_loss = profit;
                    }
                }
            }
        }
    }
    
    m_stats.total_profit = m_stats.gross_profit;
    m_stats.total_loss = m_stats.gross_loss;
    m_stats.net_profit = m_stats.gross_profit + m_stats.gross_loss;
}

//+------------------------------------------------------------------+
//| Update equity curve                                              |
//+------------------------------------------------------------------+
void CPerformanceTracker::UpdateEquityCurve()
{
    int size = ArraySize(m_equity_curve);
    double current_equity = m_account.Equity();
    
    // Shift array if full
    if(size >= 10000) {
        for(int i = 0; i < size - 1; i++) {
            m_equity_curve[i] = m_equity_curve[i + 1];
        }
        m_equity_curve[size - 1] = current_equity;
    } else {
        ArrayResize(m_equity_curve, size + 1);
        m_equity_curve[size] = current_equity;
    }
    
    CalculateDrawdownCurve();
}

//+------------------------------------------------------------------+
//| Calculate drawdown curve                                         |
//+------------------------------------------------------------------+
void CPerformanceTracker::CalculateDrawdownCurve()
{
    int size = ArraySize(m_equity_curve);
    ArrayResize(m_drawdown_curve, size);
    
    double peak = 0;
    
    for(int i = 0; i < size; i++) {
        if(m_equity_curve[i] > peak) {
            peak = m_equity_curve[i];
        }
        
        if(peak > 0) {
            m_drawdown_curve[i] = ((peak - m_equity_curve[i]) / peak) * 100.0;
        } else {
            m_drawdown_curve[i] = 0;
        }
    }
}

//+------------------------------------------------------------------+
//| Get current drawdown                                             |
//+------------------------------------------------------------------+
double CPerformanceTracker::GetCurrentDrawdown()
{
    double current_balance = m_account.Balance();
    if(m_stats.peak_balance > current_balance) {
        return m_stats.peak_balance - current_balance;
    }
    return 0;
}

//+------------------------------------------------------------------+
//| Get current drawdown percentage                                  |
//+------------------------------------------------------------------+
double CPerformanceTracker::GetCurrentDrawdownPercent()
{
    double current_balance = m_account.Balance();
    if(m_stats.peak_balance > current_balance && m_stats.peak_balance > 0) {
        return ((m_stats.peak_balance - current_balance) / m_stats.peak_balance) * 100.0;
    }
    return 0;
}

//+------------------------------------------------------------------+
//| Calculate consecutive statistics                                 |
//+------------------------------------------------------------------+
void CPerformanceTracker::CalculateConsecutiveStats()
{
    HistorySelect(m_start_time, TimeCurrent());
    int total_deals = HistoryDealsTotal();
    
    int current_wins = 0;
    int current_losses = 0;
    int max_wins = 0;
    int max_losses = 0;
    
    for(int i = 0; i < total_deals; i++) {
        if(m_history_deal.SelectByIndex(i)) {
            if(m_history_deal.Entry() == DEAL_ENTRY_OUT) {
                double profit = m_history_deal.Profit() + m_history_deal.Swap() + m_history_deal.Commission();
                
                if(profit > 0) {
                    current_wins++;
                    current_losses = 0;
                    if(current_wins > max_wins) {
                        max_wins = current_wins;
                    }
                } else if(profit < 0) {
                    current_losses++;
                    current_wins = 0;
                    if(current_losses > max_losses) {
                        max_losses = current_losses;
                    }
                }
            }
        }
    }
    
    m_stats.max_consecutive_wins = max_wins;
    m_stats.max_consecutive_losses = max_losses;
    m_stats.current_consecutive_wins = current_wins;
    m_stats.current_consecutive_losses = current_losses;
}

//+------------------------------------------------------------------+
//| Update daily returns                                             |
//+------------------------------------------------------------------+
void CPerformanceTracker::UpdateDailyReturns()
{
    static double previous_balance = 0;
    static datetime last_day = 0;
    
    datetime current_time = TimeCurrent();
    MqlDateTime dt;
    TimeToStruct(current_time, dt);
    
    if(dt.day != last_day) {
        double current_balance = m_account.Balance();
        
        if(previous_balance > 0) {
            double daily_return = ((current_balance - previous_balance) / previous_balance) * 100.0;
            
            // Add to daily returns array
            int day_of_year = dt.day_of_year - 1;
            if(day_of_year >= 0 && day_of_year < 366) {
                m_stats.daily_returns[day_of_year] = daily_return;
            }
            
            // Update rolling daily returns array
            int size = ArraySize(m_daily_returns);
            if(size >= 366) {
                for(int i = 0; i < size - 1; i++) {
                    m_daily_returns[i] = m_daily_returns[i + 1];
                }
                m_daily_returns[size - 1] = daily_return;
            } else {
                ArrayResize(m_daily_returns, size + 1);
                m_daily_returns[size] = daily_return;
            }
        }
        
        previous_balance = current_balance;
        last_day = dt.day;
    }
}

//+------------------------------------------------------------------+
//| Calculate annual return                                          |
//+------------------------------------------------------------------+
double CPerformanceTracker::CalculateAnnualReturn()
{
    datetime current_time = TimeCurrent();
    double days_elapsed = (double)(current_time - m_start_time) / (24 * 3600);
    
    if(days_elapsed > 0 && m_initial_balance > 0) {
        double total_return = ((m_account.Balance() - m_initial_balance) / m_initial_balance);
        double annual_return = MathPow(1.0 + total_return, 365.0 / days_elapsed) - 1.0;
        return annual_return * 100.0;
    }
    
    return 0;
}

//+------------------------------------------------------------------+
//| Generate performance report                                      |
//+------------------------------------------------------------------+
string CPerformanceTracker::GeneratePerformanceReport()
{
    UpdatePerformance();
    
    string report = "=== PERFORMANCE REPORT ===\n";
    report += "Generated: " + TimeToString(TimeCurrent()) + "\n\n";
    
    report += "BASIC STATISTICS:\n";
    report += StringFormat("Total Trades: %d\n", m_stats.total_trades);
    report += StringFormat("Winning Trades: %d (%.1f%%)\n", m_stats.winning_trades, m_stats.win_rate);
    report += StringFormat("Losing Trades: %d (%.1f%%)\n", m_stats.losing_trades, m_stats.loss_rate);
    report += StringFormat("Net Profit: %.2f\n", m_stats.net_profit);
    report += StringFormat("Profit Factor: %.2f\n", m_stats.profit_factor);
    report += StringFormat("Expected Payoff: %.2f\n", m_stats.expected_payoff);
    report += "\n";
    
    report += "RISK METRICS:\n";
    report += StringFormat("Max Drawdown: %.2f (%.1f%%)\n", m_stats.max_drawdown, m_stats.max_drawdown_percent);
    report += StringFormat("Current Drawdown: %.2f (%.1f%%)\n", m_stats.current_drawdown, m_stats.current_drawdown_percent);
    report += StringFormat("Recovery Factor: %.2f\n", m_stats.recovery_factor);
    report += StringFormat("Sharpe Ratio: %.2f\n", m_stats.sharpe_ratio);
    report += StringFormat("Sortino Ratio: %.2f\n", m_stats.sortino_ratio);
    report += "\n";
    
    report += "ADVANCED METRICS:\n";
    report += StringFormat("Annual Return: %.1f%%\n", m_stats.annual_return);
    report += StringFormat("Volatility: %.1f%%\n", m_stats.volatility);
    report += StringFormat("Calmar Ratio: %.2f\n", m_stats.calmar_ratio);
    report += StringFormat("VaR (95%%): %.2f\n", m_stats.var_95);
    report += StringFormat("CVaR (95%%): %.2f\n", m_stats.cvar_95);
    report += "\n";
    
    return report;
}

//+------------------------------------------------------------------+
//| Reset performance tracker                                        |
//+------------------------------------------------------------------+
void CPerformanceTracker::Reset()
{
    ZeroMemory(m_stats);
    m_initial_balance = m_account.Balance();
    m_peak_balance = m_initial_balance;
    m_valley_balance = m_initial_balance;
    m_start_time = TimeCurrent();
    m_last_calculation_time = 0;
    
    ArrayInitialize(m_daily_returns, 0);
    ArrayInitialize(m_equity_curve, 0);
    ArrayInitialize(m_drawdown_curve, 0);
    
    Print("Performance Tracker reset");
}

//+------------------------------------------------------------------+