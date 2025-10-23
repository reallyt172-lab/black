//+------------------------------------------------------------------+
//|                                           MoneyManagement.mqh |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"

#include <Trade\Trade.mqh>
#include <Trade\AccountInfo.mqh>
#include <Trade\PositionInfo.mqh>

//+------------------------------------------------------------------+
//| Money Management Class                                           |
//+------------------------------------------------------------------+
class CMoneyManagement
{
private:
    CAccountInfo      m_account;
    CPositionInfo     m_position;
    
    // Risk parameters
    double            m_risk_percent;
    double            m_max_risk_percent;
    double            m_max_daily_loss;
    double            m_max_daily_profit;
    double            m_max_drawdown;
    
    // Kelly Criterion parameters
    double            m_win_rate;
    double            m_avg_win;
    double            m_avg_loss;
    double            m_kelly_fraction;
    
    // Position sizing parameters
    double            m_base_lot_size;
    double            m_max_lot_size;
    double            m_min_lot_size;
    double            m_lot_step;
    
    // Performance tracking
    double            m_daily_start_balance;
    datetime          m_daily_start_time;
    double            m_peak_balance;
    double            m_current_drawdown;
    int               m_consecutive_losses;
    int               m_consecutive_wins;
    
    // Martingale/Anti-Martingale
    bool              m_use_martingale;
    bool              m_use_anti_martingale;
    double            m_martingale_multiplier;
    int               m_max_martingale_steps;
    
    // Portfolio heat
    double            m_portfolio_heat;
    double            m_max_portfolio_heat;
    
public:
    //--- Constructor
    CMoneyManagement();
    
    //--- Initialization
    bool              Initialize(double risk_percent, double max_risk, double max_daily_loss, double max_daily_profit);
    
    //--- Risk calculation methods
    double            CalculateLotSize(double stop_loss_points, double entry_price = 0);
    double            CalculateKellyLotSize(double win_rate, double avg_win, double avg_loss);
    double            CalculateFixedFractionalLotSize(double risk_amount);
    double            CalculateVolatilityAdjustedLotSize(double atr_value, double volatility_period = 14);
    
    //--- Position sizing strategies
    double            GetOptimalLotSize(ENUM_POSITION_TYPE position_type, double entry_price, double stop_loss, double take_profit);
    double            GetMartingaleLotSize(bool is_loss);
    double            GetAntiMartingaleLotSize(bool is_win);
    
    //--- Risk management
    bool              IsRiskAcceptable(double lot_size, double stop_loss_points);
    bool              CanOpenPosition(double lot_size);
    bool              CheckDailyLimits();
    bool              CheckDrawdownLimit();
    bool              CheckPortfolioHeat();
    
    //--- Portfolio management
    void              UpdatePortfolioHeat();
    double            GetCurrentPortfolioHeat();
    double            GetMaxAllowedRisk();
    
    //--- Performance tracking
    void              UpdatePerformanceMetrics(double profit, bool is_win);
    void              ResetDailyMetrics();
    double            GetCurrentDrawdown();
    double            GetDailyPnL();
    double            GetDailyPnLPercent();
    
    //--- Kelly Criterion
    void              UpdateKellyCriterion(double win_rate, double avg_win, double avg_loss);
    double            GetKellyFraction();
    
    //--- Utility methods
    void              SetRiskParameters(double risk_percent, double max_risk, double max_daily_loss, double max_daily_profit);
    void              SetMartingaleParameters(bool use_martingale, double multiplier, int max_steps);
    void              SetAntiMartingaleParameters(bool use_anti_martingale, double multiplier);
    void              SetPortfolioHeatLimit(double max_heat);
    
    //--- Getters
    double            GetRiskPercent() { return m_risk_percent; }
    double            GetMaxRiskPercent() { return m_max_risk_percent; }
    double            GetMaxDailyLoss() { return m_max_daily_loss; }
    double            GetMaxDailyProfit() { return m_max_daily_profit; }
    double            GetConsecutiveLosses() { return m_consecutive_losses; }
    double            GetConsecutiveWins() { return m_consecutive_wins; }
};

//+------------------------------------------------------------------+
//| Constructor                                                      |
//+------------------------------------------------------------------+
CMoneyManagement::CMoneyManagement()
{
    m_risk_percent = 2.0;
    m_max_risk_percent = 10.0;
    m_max_daily_loss = 5.0;
    m_max_daily_profit = 10.0;
    m_max_drawdown = 20.0;
    
    m_win_rate = 0.5;
    m_avg_win = 100.0;
    m_avg_loss = 100.0;
    m_kelly_fraction = 0.0;
    
    m_base_lot_size = 0.01;
    m_max_lot_size = 1.0;
    m_min_lot_size = 0.01;
    m_lot_step = 0.01;
    
    m_daily_start_balance = m_account.Balance();
    m_daily_start_time = TimeCurrent();
    m_peak_balance = m_account.Balance();
    m_current_drawdown = 0.0;
    m_consecutive_losses = 0;
    m_consecutive_wins = 0;
    
    m_use_martingale = false;
    m_use_anti_martingale = false;
    m_martingale_multiplier = 2.0;
    m_max_martingale_steps = 3;
    
    m_portfolio_heat = 0.0;
    m_max_portfolio_heat = 6.0;
}

//+------------------------------------------------------------------+
//| Initialize money management system                               |
//+------------------------------------------------------------------+
bool CMoneyManagement::Initialize(double risk_percent, double max_risk, double max_daily_loss, double max_daily_profit)
{
    m_risk_percent = risk_percent;
    m_max_risk_percent = max_risk;
    m_max_daily_loss = max_daily_loss;
    m_max_daily_profit = max_daily_profit;
    
    m_daily_start_balance = m_account.Balance();
    m_daily_start_time = TimeCurrent();
    m_peak_balance = m_account.Balance();
    
    // Get symbol specifications
    m_min_lot_size = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
    m_max_lot_size = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
    m_lot_step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
    
    return true;
}

//+------------------------------------------------------------------+
//| Calculate lot size based on risk percentage                     |
//+------------------------------------------------------------------+
double CMoneyManagement::CalculateLotSize(double stop_loss_points, double entry_price = 0)
{
    if(stop_loss_points <= 0) return m_min_lot_size;
    
    double balance = m_account.Balance();
    double risk_amount = balance * m_risk_percent / 100.0;
    
    // Get tick value
    double tick_value = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    if(tick_value == 0) return m_min_lot_size;
    
    // Calculate lot size
    double lot_size = risk_amount / (stop_loss_points * tick_value);
    
    // Normalize lot size
    lot_size = MathMax(m_min_lot_size, MathMin(m_max_lot_size, lot_size));
    lot_size = MathRound(lot_size / m_lot_step) * m_lot_step;
    
    return lot_size;
}

//+------------------------------------------------------------------+
//| Calculate Kelly Criterion lot size                              |
//+------------------------------------------------------------------+
double CMoneyManagement::CalculateKellyLotSize(double win_rate, double avg_win, double avg_loss)
{
    if(avg_loss <= 0 || win_rate <= 0 || win_rate >= 1) return m_min_lot_size;
    
    // Kelly fraction = (bp - q) / b
    // where b = avg_win/avg_loss, p = win_rate, q = 1 - win_rate
    double b = avg_win / avg_loss;
    double p = win_rate;
    double q = 1.0 - win_rate;
    
    m_kelly_fraction = (b * p - q) / b;
    
    // Apply Kelly fraction with safety factor (typically 25% of full Kelly)
    double safe_kelly = m_kelly_fraction * 0.25;
    safe_kelly = MathMax(0, MathMin(0.1, safe_kelly)); // Cap at 10% of balance
    
    double balance = m_account.Balance();
    double risk_amount = balance * safe_kelly;
    
    // Convert to lot size (simplified)
    double lot_size = risk_amount / (balance * 0.01); // Assume 1% risk per 0.01 lot
    
    // Normalize
    lot_size = MathMax(m_min_lot_size, MathMin(m_max_lot_size, lot_size));
    lot_size = MathRound(lot_size / m_lot_step) * m_lot_step;
    
    return lot_size;
}

//+------------------------------------------------------------------+
//| Calculate fixed fractional lot size                             |
//+------------------------------------------------------------------+
double CMoneyManagement::CalculateFixedFractionalLotSize(double risk_amount)
{
    double balance = m_account.Balance();
    if(balance <= 0) return m_min_lot_size;
    
    double fraction = risk_amount / balance;
    double lot_size = fraction * balance / 1000.0; // Simplified conversion
    
    // Normalize
    lot_size = MathMax(m_min_lot_size, MathMin(m_max_lot_size, lot_size));
    lot_size = MathRound(lot_size / m_lot_step) * m_lot_step;
    
    return lot_size;
}

//+------------------------------------------------------------------+
//| Calculate volatility adjusted lot size                          |
//+------------------------------------------------------------------+
double CMoneyManagement::CalculateVolatilityAdjustedLotSize(double atr_value, double volatility_period = 14)
{
    if(atr_value <= 0) return m_min_lot_size;
    
    double balance = m_account.Balance();
    double risk_amount = balance * m_risk_percent / 100.0;
    
    // Adjust risk based on volatility
    double volatility_multiplier = 1.0;
    double normal_atr = atr_value; // This should be compared to historical average
    
    // If volatility is high, reduce position size
    if(atr_value > normal_atr * 1.5) {
        volatility_multiplier = 0.7;
    } else if(atr_value < normal_atr * 0.5) {
        volatility_multiplier = 1.3;
    }
    
    double adjusted_risk = risk_amount * volatility_multiplier;
    double tick_value = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    double lot_size = adjusted_risk / (atr_value * tick_value * 2.0); // Use 2*ATR as stop
    
    // Normalize
    lot_size = MathMax(m_min_lot_size, MathMin(m_max_lot_size, lot_size));
    lot_size = MathRound(lot_size / m_lot_step) * m_lot_step;
    
    return lot_size;
}

//+------------------------------------------------------------------+
//| Get optimal lot size based on strategy                          |
//+------------------------------------------------------------------+
double CMoneyManagement::GetOptimalLotSize(ENUM_POSITION_TYPE position_type, double entry_price, double stop_loss, double take_profit)
{
    double stop_loss_points = MathAbs(entry_price - stop_loss) / _Point;
    
    // Calculate base lot size
    double lot_size = CalculateLotSize(stop_loss_points, entry_price);
    
    // Apply consecutive loss/win adjustments
    if(m_use_martingale && m_consecutive_losses > 0) {
        lot_size = GetMartingaleLotSize(true);
    } else if(m_use_anti_martingale && m_consecutive_wins > 0) {
        lot_size = GetAntiMartingaleLotSize(true);
    }
    
    // Check risk limits
    if(!IsRiskAcceptable(lot_size, stop_loss_points)) {
        lot_size = m_min_lot_size;
    }
    
    return lot_size;
}

//+------------------------------------------------------------------+
//| Get Martingale lot size                                          |
//+------------------------------------------------------------------+
double CMoneyManagement::GetMartingaleLotSize(bool is_loss)
{
    if(!m_use_martingale || !is_loss) return m_base_lot_size;
    
    int steps = MathMin(m_consecutive_losses, m_max_martingale_steps);
    double multiplier = MathPow(m_martingale_multiplier, steps);
    double lot_size = m_base_lot_size * multiplier;
    
    // Normalize and check limits
    lot_size = MathMax(m_min_lot_size, MathMin(m_max_lot_size, lot_size));
    lot_size = MathRound(lot_size / m_lot_step) * m_lot_step;
    
    return lot_size;
}

//+------------------------------------------------------------------+
//| Get Anti-Martingale lot size                                     |
//+------------------------------------------------------------------+
double CMoneyManagement::GetAntiMartingaleLotSize(bool is_win)
{
    if(!m_use_anti_martingale || !is_win) return m_base_lot_size;
    
    double multiplier = 1.0 + (m_consecutive_wins * 0.1); // Increase by 10% per win
    double lot_size = m_base_lot_size * multiplier;
    
    // Normalize and check limits
    lot_size = MathMax(m_min_lot_size, MathMin(m_max_lot_size, lot_size));
    lot_size = MathRound(lot_size / m_lot_step) * m_lot_step;
    
    return lot_size;
}

//+------------------------------------------------------------------+
//| Check if risk is acceptable                                      |
//+------------------------------------------------------------------+
bool CMoneyManagement::IsRiskAcceptable(double lot_size, double stop_loss_points)
{
    double tick_value = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    double risk_amount = lot_size * stop_loss_points * tick_value;
    double balance = m_account.Balance();
    double risk_percent = (risk_amount / balance) * 100.0;
    
    return risk_percent <= m_max_risk_percent;
}

//+------------------------------------------------------------------+
//| Check if can open position                                       |
//+------------------------------------------------------------------+
bool CMoneyManagement::CanOpenPosition(double lot_size)
{
    // Check daily limits
    if(!CheckDailyLimits()) return false;
    
    // Check drawdown limit
    if(!CheckDrawdownLimit()) return false;
    
    // Check portfolio heat
    if(!CheckPortfolioHeat()) return false;
    
    // Check margin requirements
    double required_margin = 0;
    if(!OrderCalcMargin(ORDER_TYPE_BUY, _Symbol, lot_size, SymbolInfoDouble(_Symbol, SYMBOL_ASK), required_margin)) {
        return false;
    }
    
    double free_margin = m_account.FreeMargin();
    if(required_margin > free_margin * 0.8) { // Use max 80% of free margin
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Check daily limits                                               |
//+------------------------------------------------------------------+
bool CMoneyManagement::CheckDailyLimits()
{
    double daily_pnl_percent = GetDailyPnLPercent();
    
    // Check daily loss limit
    if(daily_pnl_percent <= -m_max_daily_loss) {
        return false;
    }
    
    // Check daily profit limit
    if(daily_pnl_percent >= m_max_daily_profit) {
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Check drawdown limit                                             |
//+------------------------------------------------------------------+
bool CMoneyManagement::CheckDrawdownLimit()
{
    UpdatePortfolioHeat(); // This also updates drawdown
    return m_current_drawdown < m_max_drawdown;
}

//+------------------------------------------------------------------+
//| Check portfolio heat                                             |
//+------------------------------------------------------------------+
bool CMoneyManagement::CheckPortfolioHeat()
{
    UpdatePortfolioHeat();
    return m_portfolio_heat < m_max_portfolio_heat;
}

//+------------------------------------------------------------------+
//| Update portfolio heat                                            |
//+------------------------------------------------------------------+
void CMoneyManagement::UpdatePortfolioHeat()
{
    double total_risk = 0;
    double balance = m_account.Balance();
    
    // Calculate risk from all open positions
    for(int i = 0; i < PositionsTotal(); i++) {
        if(m_position.SelectByIndex(i)) {
            double position_risk = 0;
            double volume = m_position.Volume();
            double open_price = m_position.PriceOpen();
            double stop_loss = m_position.StopLoss();
            
            if(stop_loss > 0) {
                double risk_points = MathAbs(open_price - stop_loss) / _Point;
                double tick_value = SymbolInfoDouble(m_position.Symbol(), SYMBOL_TRADE_TICK_VALUE);
                position_risk = volume * risk_points * tick_value;
            }
            
            total_risk += position_risk;
        }
    }
    
    m_portfolio_heat = (total_risk / balance) * 100.0;
    
    // Update drawdown
    double current_balance = m_account.Balance();
    if(current_balance > m_peak_balance) {
        m_peak_balance = current_balance;
        m_current_drawdown = 0;
    } else {
        m_current_drawdown = ((m_peak_balance - current_balance) / m_peak_balance) * 100.0;
    }
}

//+------------------------------------------------------------------+
//| Get current portfolio heat                                       |
//+------------------------------------------------------------------+
double CMoneyManagement::GetCurrentPortfolioHeat()
{
    UpdatePortfolioHeat();
    return m_portfolio_heat;
}

//+------------------------------------------------------------------+
//| Get maximum allowed risk                                         |
//+------------------------------------------------------------------+
double CMoneyManagement::GetMaxAllowedRisk()
{
    double remaining_heat = m_max_portfolio_heat - m_portfolio_heat;
    double balance = m_account.Balance();
    return (remaining_heat / 100.0) * balance;
}

//+------------------------------------------------------------------+
//| Update performance metrics                                       |
//+------------------------------------------------------------------+
void CMoneyManagement::UpdatePerformanceMetrics(double profit, bool is_win)
{
    if(is_win) {
        m_consecutive_wins++;
        m_consecutive_losses = 0;
        m_avg_win = (m_avg_win + profit) / 2.0; // Simple moving average
    } else {
        m_consecutive_losses++;
        m_consecutive_wins = 0;
        m_avg_loss = (m_avg_loss + MathAbs(profit)) / 2.0; // Simple moving average
    }
    
    // Update win rate (simplified)
    static int total_trades = 0;
    static int winning_trades = 0;
    
    total_trades++;
    if(is_win) winning_trades++;
    
    if(total_trades > 0) {
        m_win_rate = (double)winning_trades / total_trades;
    }
    
    // Update Kelly criterion
    UpdateKellyCriterion(m_win_rate, m_avg_win, m_avg_loss);
}

//+------------------------------------------------------------------+
//| Reset daily metrics                                              |
//+------------------------------------------------------------------+
void CMoneyManagement::ResetDailyMetrics()
{
    m_daily_start_balance = m_account.Balance();
    m_daily_start_time = TimeCurrent();
}

//+------------------------------------------------------------------+
//| Get current drawdown                                             |
//+------------------------------------------------------------------+
double CMoneyManagement::GetCurrentDrawdown()
{
    UpdatePortfolioHeat(); // This updates drawdown too
    return m_current_drawdown;
}

//+------------------------------------------------------------------+
//| Get daily P&L                                                    |
//+------------------------------------------------------------------+
double CMoneyManagement::GetDailyPnL()
{
    return m_account.Balance() - m_daily_start_balance;
}

//+------------------------------------------------------------------+
//| Get daily P&L percentage                                         |
//+------------------------------------------------------------------+
double CMoneyManagement::GetDailyPnLPercent()
{
    if(m_daily_start_balance <= 0) return 0;
    return ((m_account.Balance() - m_daily_start_balance) / m_daily_start_balance) * 100.0;
}

//+------------------------------------------------------------------+
//| Update Kelly Criterion                                           |
//+------------------------------------------------------------------+
void CMoneyManagement::UpdateKellyCriterion(double win_rate, double avg_win, double avg_loss)
{
    m_win_rate = win_rate;
    m_avg_win = avg_win;
    m_avg_loss = avg_loss;
    
    if(avg_loss > 0 && win_rate > 0 && win_rate < 1) {
        double b = avg_win / avg_loss;
        double p = win_rate;
        double q = 1.0 - win_rate;
        
        m_kelly_fraction = (b * p - q) / b;
        m_kelly_fraction = MathMax(0, MathMin(0.25, m_kelly_fraction)); // Cap at 25%
    }
}

//+------------------------------------------------------------------+
//| Get Kelly fraction                                               |
//+------------------------------------------------------------------+
double CMoneyManagement::GetKellyFraction()
{
    return m_kelly_fraction;
}

//+------------------------------------------------------------------+
//| Set risk parameters                                              |
//+------------------------------------------------------------------+
void CMoneyManagement::SetRiskParameters(double risk_percent, double max_risk, double max_daily_loss, double max_daily_profit)
{
    m_risk_percent = risk_percent;
    m_max_risk_percent = max_risk;
    m_max_daily_loss = max_daily_loss;
    m_max_daily_profit = max_daily_profit;
}

//+------------------------------------------------------------------+
//| Set Martingale parameters                                        |
//+------------------------------------------------------------------+
void CMoneyManagement::SetMartingaleParameters(bool use_martingale, double multiplier, int max_steps)
{
    m_use_martingale = use_martingale;
    m_martingale_multiplier = multiplier;
    m_max_martingale_steps = max_steps;
}

//+------------------------------------------------------------------+
//| Set Anti-Martingale parameters                                   |
//+------------------------------------------------------------------+
void CMoneyManagement::SetAntiMartingaleParameters(bool use_anti_martingale, double multiplier)
{
    m_use_anti_martingale = use_anti_martingale;
    // Anti-martingale multiplier is handled in the calculation method
}

//+------------------------------------------------------------------+
//| Set portfolio heat limit                                         |
//+------------------------------------------------------------------+
void CMoneyManagement::SetPortfolioHeatLimit(double max_heat)
{
    m_max_portfolio_heat = max_heat;
}

//+------------------------------------------------------------------+