//+------------------------------------------------------------------+
//|                                           ProfitMaximizer_EA.mq5 |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\PositionInfo.mqh>
#include <Trade\AccountInfo.mqh>
#include <Indicators\Indicators.mqh>

//--- Input parameters
input group "=== TRADING SETTINGS ==="
input double   InpLotSize = 0.01;           // Lot size
input int      InpMagicNumber = 123456;     // Magic number
input double   InpStopLoss = 100;           // Stop Loss (points)
input double   InpTakeProfit = 200;         // Take Profit (points)
input bool     InpUseTrailingStop = true;   // Use trailing stop
input double   InpTrailingStop = 50;        // Trailing stop (points)
input double   InpTrailingStep = 10;        // Trailing step (points)

input group "=== RISK MANAGEMENT ==="
input double   InpRiskPercent = 2.0;        // Risk per trade (%)
input double   InpMaxDailyLoss = 5.0;       // Max daily loss (%)
input double   InpMaxDailyProfit = 10.0;    // Max daily profit (%)
input bool     InpUseMoneyManagement = true; // Use money management

input group "=== STRATEGY SETTINGS ==="
input int      InpFastMA = 12;              // Fast MA period
input int      InpSlowMA = 26;              // Slow MA period
input int      InpSignalMA = 9;             // Signal MA period
input int      InpRSIPeriod = 14;           // RSI period
input double   InpRSIOverbought = 70;       // RSI overbought level
input double   InpRSIOversold = 30;         // RSI oversold level
input int      InpBBPeriod = 20;            // Bollinger Bands period
input double   InpBBDeviation = 2.0;        // Bollinger Bands deviation

input group "=== TIME FILTERS ==="
input bool     InpUseTimeFilter = true;     // Use time filter
input int      InpStartHour = 8;            // Start trading hour
input int      InpEndHour = 18;             // End trading hour
input bool     InpTradeFriday = false;      // Trade on Friday

input group "=== OPTIMIZATION ==="
input bool     InpUseMultiTimeframe = true; // Use multi-timeframe analysis
input bool     InpUseTrendFilter = true;    // Use trend filter
input double   InpMinProfitRatio = 2.0;     // Minimum profit ratio (R:R)

//--- Global variables
CTrade         m_trade;
CPositionInfo  m_position;
CAccountInfo   m_account;
CiMACD        m_macd;
CiRSI         m_rsi;
CiBands       m_bands;
CiMA          m_ma_fast;
CiMA          m_ma_slow;

datetime       m_last_bar_time;
double         m_daily_start_balance;
datetime       m_daily_start_time;
int            m_total_positions;
double         m_total_profit;
bool           m_trading_allowed;

//--- Performance tracking
struct PerformanceData {
    int total_trades;
    int winning_trades;
    int losing_trades;
    double total_profit;
    double total_loss;
    double max_drawdown;
    double current_drawdown;
    double peak_balance;
    double win_rate;
    double profit_factor;
    double average_win;
    double average_loss;
    double sharpe_ratio;
};

PerformanceData g_performance;

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit()
{
    //--- Initialize trade object
    m_trade.SetExpertMagicNumber(InpMagicNumber);
    m_trade.SetDeviationInPoints(10);
    m_trade.SetTypeFilling(ORDER_FILLING_FOK);
    
    //--- Initialize indicators
    if(!InitializeIndicators()) {
        Print("Failed to initialize indicators");
        return INIT_FAILED;
    }
    
    //--- Initialize variables
    m_last_bar_time = 0;
    m_daily_start_balance = m_account.Balance();
    m_daily_start_time = TimeCurrent();
    m_total_positions = 0;
    m_total_profit = 0.0;
    m_trading_allowed = true;
    
    //--- Initialize performance tracking
    InitializePerformance();
    
    //--- Create info panel
    CreateInfoPanel();
    
    Print("ProfitMaximizer EA initialized successfully");
    return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Expert deinitialization function                                 |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    //--- Clean up
    ObjectsDeleteAll(0, "PM_");
    Print("ProfitMaximizer EA deinitialized. Reason: ", reason);
}

//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick()
{
    //--- Check if new bar
    if(!IsNewBar()) return;
    
    //--- Update performance metrics
    UpdatePerformance();
    
    //--- Check daily limits
    if(!CheckDailyLimits()) {
        m_trading_allowed = false;
        return;
    }
    
    //--- Reset daily limits at new day
    if(IsNewDay()) {
        ResetDailyLimits();
        m_trading_allowed = true;
    }
    
    //--- Check time filter
    if(InpUseTimeFilter && !IsTimeToTrade()) return;
    
    //--- Update indicators
    if(!UpdateIndicators()) return;
    
    //--- Manage existing positions
    ManagePositions();
    
    //--- Check for new signals
    if(m_trading_allowed && CanOpenNewPosition()) {
        CheckForSignals();
    }
    
    //--- Update info panel
    UpdateInfoPanel();
}

//+------------------------------------------------------------------+
//| Initialize indicators                                            |
//+------------------------------------------------------------------+
bool InitializeIndicators()
{
    //--- MACD
    if(!m_macd.Create(_Symbol, _Period, InpFastMA, InpSlowMA, InpSignalMA, PRICE_CLOSE)) {
        Print("Failed to create MACD indicator");
        return false;
    }
    
    //--- RSI
    if(!m_rsi.Create(_Symbol, _Period, InpRSIPeriod, PRICE_CLOSE)) {
        Print("Failed to create RSI indicator");
        return false;
    }
    
    //--- Bollinger Bands
    if(!m_bands.Create(_Symbol, _Period, InpBBPeriod, 0, InpBBDeviation, PRICE_CLOSE)) {
        Print("Failed to create Bollinger Bands indicator");
        return false;
    }
    
    //--- Moving Averages
    if(!m_ma_fast.Create(_Symbol, _Period, InpFastMA, 0, MODE_EMA, PRICE_CLOSE)) {
        Print("Failed to create Fast MA indicator");
        return false;
    }
    
    if(!m_ma_slow.Create(_Symbol, _Period, InpSlowMA, 0, MODE_EMA, PRICE_CLOSE)) {
        Print("Failed to create Slow MA indicator");
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Update indicators                                                |
//+------------------------------------------------------------------+
bool UpdateIndicators()
{
    if(!m_macd.Refresh()) return false;
    if(!m_rsi.Refresh()) return false;
    if(!m_bands.Refresh()) return false;
    if(!m_ma_fast.Refresh()) return false;
    if(!m_ma_slow.Refresh()) return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Check for trading signals                                        |
//+------------------------------------------------------------------+
void CheckForSignals()
{
    //--- Get current values
    double macd_main = m_macd.Main(0);
    double macd_signal = m_macd.Signal(0);
    double macd_main_prev = m_macd.Main(1);
    double macd_signal_prev = m_macd.Signal(1);
    
    double rsi_current = m_rsi.Main(0);
    
    double bb_upper = m_bands.Upper(0);
    double bb_lower = m_bands.Lower(0);
    double bb_middle = m_bands.Base(0);
    
    double ma_fast = m_ma_fast.Main(0);
    double ma_slow = m_ma_slow.Main(0);
    
    double current_price = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    
    //--- Multi-timeframe analysis
    bool higher_tf_bullish = true;
    bool higher_tf_bearish = true;
    
    if(InpUseMultiTimeframe) {
        higher_tf_bullish = IsHigherTimeframeBullish();
        higher_tf_bearish = IsHigherTimeframeBearish();
    }
    
    //--- Trend filter
    bool trend_bullish = true;
    bool trend_bearish = true;
    
    if(InpUseTrendFilter) {
        trend_bullish = (ma_fast > ma_slow) && (current_price > bb_middle);
        trend_bearish = (ma_fast < ma_slow) && (current_price < bb_middle);
    }
    
    //--- Buy signal conditions
    bool buy_signal = false;
    if(macd_main > macd_signal && macd_main_prev <= macd_signal_prev && // MACD crossover
       rsi_current > InpRSIOversold && rsi_current < InpRSIOverbought && // RSI in range
       current_price > bb_lower && // Above BB lower band
       ma_fast > ma_slow && // Fast MA above slow MA
       higher_tf_bullish && trend_bullish) {
        buy_signal = true;
    }
    
    //--- Sell signal conditions
    bool sell_signal = false;
    if(macd_main < macd_signal && macd_main_prev >= macd_signal_prev && // MACD crossover
       rsi_current < InpRSIOverbought && rsi_current > InpRSIOversold && // RSI in range
       current_price < bb_upper && // Below BB upper band
       ma_fast < ma_slow && // Fast MA below slow MA
       higher_tf_bearish && trend_bearish) {
        sell_signal = true;
    }
    
    //--- Execute trades
    if(buy_signal) {
        OpenBuyPosition();
    } else if(sell_signal) {
        OpenSellPosition();
    }
}

//+------------------------------------------------------------------+
//| Open buy position                                                |
//+------------------------------------------------------------------+
void OpenBuyPosition()
{
    double lot_size = CalculateLotSize();
    double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    double sl = ask - InpStopLoss * _Point;
    double tp = ask + InpTakeProfit * _Point;
    
    //--- Check profit ratio
    double risk = ask - sl;
    double reward = tp - ask;
    if(reward / risk < InpMinProfitRatio) {
        Print("Trade rejected: Profit ratio too low");
        return;
    }
    
    if(m_trade.Buy(lot_size, _Symbol, ask, sl, tp, "ProfitMaximizer Buy")) {
        Print("Buy position opened successfully");
        g_performance.total_trades++;
    } else {
        Print("Failed to open buy position. Error: ", GetLastError());
    }
}

//+------------------------------------------------------------------+
//| Open sell position                                               |
//+------------------------------------------------------------------+
void OpenSellPosition()
{
    double lot_size = CalculateLotSize();
    double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
    double sl = bid + InpStopLoss * _Point;
    double tp = bid - InpTakeProfit * _Point;
    
    //--- Check profit ratio
    double risk = sl - bid;
    double reward = bid - tp;
    if(reward / risk < InpMinProfitRatio) {
        Print("Trade rejected: Profit ratio too low");
        return;
    }
    
    if(m_trade.Sell(lot_size, _Symbol, bid, sl, tp, "ProfitMaximizer Sell")) {
        Print("Sell position opened successfully");
        g_performance.total_trades++;
    } else {
        Print("Failed to open sell position. Error: ", GetLastError());
    }
}

//+------------------------------------------------------------------+
//| Calculate lot size based on risk management                     |
//+------------------------------------------------------------------+
double CalculateLotSize()
{
    if(!InpUseMoneyManagement) return InpLotSize;
    
    double balance = m_account.Balance();
    double risk_amount = balance * InpRiskPercent / 100.0;
    double tick_value = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
    double lot_size = risk_amount / (InpStopLoss * tick_value);
    
    //--- Normalize lot size
    double min_lot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
    double max_lot = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
    double lot_step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
    
    lot_size = MathMax(min_lot, MathMin(max_lot, lot_size));
    lot_size = MathRound(lot_size / lot_step) * lot_step;
    
    return lot_size;
}

//+------------------------------------------------------------------+
//| Manage existing positions                                        |
//+------------------------------------------------------------------+
void ManagePositions()
{
    for(int i = PositionsTotal() - 1; i >= 0; i--) {
        if(m_position.SelectByIndex(i)) {
            if(m_position.Symbol() == _Symbol && m_position.Magic() == InpMagicNumber) {
                //--- Trailing stop
                if(InpUseTrailingStop) {
                    UpdateTrailingStop();
                }
                
                //--- Check for breakeven
                CheckBreakeven();
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Update trailing stop                                             |
//+------------------------------------------------------------------+
void UpdateTrailingStop()
{
    double current_price = (m_position.PositionType() == POSITION_TYPE_BUY) ? 
                          SymbolInfoDouble(_Symbol, SYMBOL_BID) : 
                          SymbolInfoDouble(_Symbol, SYMBOL_ASK);
    
    double new_sl = 0;
    
    if(m_position.PositionType() == POSITION_TYPE_BUY) {
        new_sl = current_price - InpTrailingStop * _Point;
        if(new_sl > m_position.StopLoss() + InpTrailingStep * _Point) {
            m_trade.PositionModify(m_position.Ticket(), new_sl, m_position.TakeProfit());
        }
    } else {
        new_sl = current_price + InpTrailingStop * _Point;
        if(new_sl < m_position.StopLoss() - InpTrailingStep * _Point) {
            m_trade.PositionModify(m_position.Ticket(), new_sl, m_position.TakeProfit());
        }
    }
}

//+------------------------------------------------------------------+
//| Check breakeven                                                  |
//+------------------------------------------------------------------+
void CheckBreakeven()
{
    double profit_points = 0;
    
    if(m_position.PositionType() == POSITION_TYPE_BUY) {
        profit_points = (SymbolInfoDouble(_Symbol, SYMBOL_BID) - m_position.PriceOpen()) / _Point;
    } else {
        profit_points = (m_position.PriceOpen() - SymbolInfoDouble(_Symbol, SYMBOL_ASK)) / _Point;
    }
    
    //--- Move to breakeven when profit is 50% of take profit
    if(profit_points >= InpTakeProfit * 0.5 && m_position.StopLoss() != m_position.PriceOpen()) {
        m_trade.PositionModify(m_position.Ticket(), m_position.PriceOpen(), m_position.TakeProfit());
        Print("Position moved to breakeven");
    }
}

//+------------------------------------------------------------------+
//| Check if new bar                                                 |
//+------------------------------------------------------------------+
bool IsNewBar()
{
    datetime current_time = iTime(_Symbol, _Period, 0);
    if(current_time != m_last_bar_time) {
        m_last_bar_time = current_time;
        return true;
    }
    return false;
}

//+------------------------------------------------------------------+
//| Check if time to trade                                           |
//+------------------------------------------------------------------+
bool IsTimeToTrade()
{
    MqlDateTime dt;
    TimeCurrent(dt);
    
    //--- Check trading hours
    if(dt.hour < InpStartHour || dt.hour >= InpEndHour) return false;
    
    //--- Check Friday trading
    if(!InpTradeFriday && dt.day_of_week == 5) return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Check if can open new position                                   |
//+------------------------------------------------------------------+
bool CanOpenNewPosition()
{
    //--- Check maximum positions
    int positions = 0;
    for(int i = 0; i < PositionsTotal(); i++) {
        if(m_position.SelectByIndex(i)) {
            if(m_position.Symbol() == _Symbol && m_position.Magic() == InpMagicNumber) {
                positions++;
            }
        }
    }
    
    return positions < 1; // Allow only one position at a time
}

//+------------------------------------------------------------------+
//| Check daily limits                                               |
//+------------------------------------------------------------------+
bool CheckDailyLimits()
{
    double current_balance = m_account.Balance();
    double daily_pnl = current_balance - m_daily_start_balance;
    double daily_pnl_percent = (daily_pnl / m_daily_start_balance) * 100.0;
    
    //--- Check daily loss limit
    if(daily_pnl_percent <= -InpMaxDailyLoss) {
        Print("Daily loss limit reached: ", daily_pnl_percent, "%");
        return false;
    }
    
    //--- Check daily profit limit
    if(daily_pnl_percent >= InpMaxDailyProfit) {
        Print("Daily profit target reached: ", daily_pnl_percent, "%");
        return false;
    }
    
    return true;
}

//+------------------------------------------------------------------+
//| Check if new day                                                 |
//+------------------------------------------------------------------+
bool IsNewDay()
{
    datetime current_time = TimeCurrent();
    MqlDateTime dt_current, dt_start;
    
    TimeToStruct(current_time, dt_current);
    TimeToStruct(m_daily_start_time, dt_start);
    
    return dt_current.day != dt_start.day;
}

//+------------------------------------------------------------------+
//| Reset daily limits                                               |
//+------------------------------------------------------------------+
void ResetDailyLimits()
{
    m_daily_start_balance = m_account.Balance();
    m_daily_start_time = TimeCurrent();
    Print("Daily limits reset. New balance: ", m_daily_start_balance);
}

//+------------------------------------------------------------------+
//| Higher timeframe analysis                                        |
//+------------------------------------------------------------------+
bool IsHigherTimeframeBullish()
{
    // Implement higher timeframe analysis
    // This is a simplified version - you can expand this
    return true;
}

bool IsHigherTimeframeBearish()
{
    // Implement higher timeframe analysis
    // This is a simplified version - you can expand this
    return true;
}

//+------------------------------------------------------------------+
//| Initialize performance tracking                                  |
//+------------------------------------------------------------------+
void InitializePerformance()
{
    ZeroMemory(g_performance);
    g_performance.peak_balance = m_account.Balance();
}

//+------------------------------------------------------------------+
//| Update performance metrics                                       |
//+------------------------------------------------------------------+
void UpdatePerformance()
{
    double current_balance = m_account.Balance();
    
    //--- Update peak balance and drawdown
    if(current_balance > g_performance.peak_balance) {
        g_performance.peak_balance = current_balance;
        g_performance.current_drawdown = 0;
    } else {
        g_performance.current_drawdown = (g_performance.peak_balance - current_balance) / g_performance.peak_balance * 100.0;
        if(g_performance.current_drawdown > g_performance.max_drawdown) {
            g_performance.max_drawdown = g_performance.current_drawdown;
        }
    }
    
    //--- Calculate win rate
    if(g_performance.total_trades > 0) {
        g_performance.win_rate = (double)g_performance.winning_trades / g_performance.total_trades * 100.0;
    }
    
    //--- Calculate profit factor
    if(g_performance.total_loss > 0) {
        g_performance.profit_factor = g_performance.total_profit / MathAbs(g_performance.total_loss);
    }
}

//+------------------------------------------------------------------+
//| Create info panel                                                |
//+------------------------------------------------------------------+
void CreateInfoPanel()
{
    int x = 10, y = 30, width = 200, height = 20;
    
    //--- Create background
    ObjectCreate(0, "PM_Background", OBJ_RECTANGLE_LABEL, 0, 0, 0);
    ObjectSetInteger(0, "PM_Background", OBJPROP_XDISTANCE, x - 5);
    ObjectSetInteger(0, "PM_Background", OBJPROP_YDISTANCE, y - 5);
    ObjectSetInteger(0, "PM_Background", OBJPROP_XSIZE, width + 10);
    ObjectSetInteger(0, "PM_Background", OBJPROP_YSIZE, height * 12 + 10);
    ObjectSetInteger(0, "PM_Background", OBJPROP_COLOR, clrBlack);
    ObjectSetInteger(0, "PM_Background", OBJPROP_BGCOLOR, clrDarkSlateGray);
    ObjectSetInteger(0, "PM_Background", OBJPROP_BORDER_COLOR, clrWhite);
    
    //--- Create labels
    string labels[] = {
        "PM_Title", "PM_Balance", "PM_Equity", "PM_Profit", "PM_Trades",
        "PM_WinRate", "PM_Drawdown", "PM_ProfitFactor", "PM_Status"
    };
    
    for(int i = 0; i < ArraySize(labels); i++) {
        ObjectCreate(0, labels[i], OBJ_LABEL, 0, 0, 0);
        ObjectSetInteger(0, labels[i], OBJPROP_XDISTANCE, x);
        ObjectSetInteger(0, labels[i], OBJPROP_YDISTANCE, y + i * height);
        ObjectSetInteger(0, labels[i], OBJPROP_COLOR, clrWhite);
        ObjectSetInteger(0, labels[i], OBJPROP_FONTSIZE, 8);
        ObjectSetString(0, labels[i], OBJPROP_FONT, "Arial");
    }
}

//+------------------------------------------------------------------+
//| Update info panel                                                |
//+------------------------------------------------------------------+
void UpdateInfoPanel()
{
    ObjectSetString(0, "PM_Title", OBJPROP_TEXT, "=== PROFIT MAXIMIZER ===");
    ObjectSetString(0, "PM_Balance", OBJPROP_TEXT, "Balance: " + DoubleToString(m_account.Balance(), 2));
    ObjectSetString(0, "PM_Equity", OBJPROP_TEXT, "Equity: " + DoubleToString(m_account.Equity(), 2));
    ObjectSetString(0, "PM_Profit", OBJPROP_TEXT, "Profit: " + DoubleToString(m_account.Profit(), 2));
    ObjectSetString(0, "PM_Trades", OBJPROP_TEXT, "Trades: " + IntegerToString(g_performance.total_trades));
    ObjectSetString(0, "PM_WinRate", OBJPROP_TEXT, "Win Rate: " + DoubleToString(g_performance.win_rate, 1) + "%");
    ObjectSetString(0, "PM_Drawdown", OBJPROP_TEXT, "Drawdown: " + DoubleToString(g_performance.current_drawdown, 2) + "%");
    ObjectSetString(0, "PM_ProfitFactor", OBJPROP_TEXT, "Profit Factor: " + DoubleToString(g_performance.profit_factor, 2));
    ObjectSetString(0, "PM_Status", OBJPROP_TEXT, "Status: " + (m_trading_allowed ? "ACTIVE" : "PAUSED"));
}

//+------------------------------------------------------------------+