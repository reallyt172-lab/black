//+------------------------------------------------------------------+
//|                                         Strategy_Optimizer.mq5 |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property script_show_inputs

//--- Input parameters
input group "=== OPTIMIZATION SETTINGS ==="
input string   InpSymbol = "EURUSD";           // Symbol to optimize
input ENUM_TIMEFRAMES InpTimeframe = PERIOD_H1; // Timeframe
input datetime InpStartDate = D'2023.01.01';   // Start date
input datetime InpEndDate = D'2024.01.01';     // End date
input double   InpInitialDeposit = 10000.0;    // Initial deposit

input group "=== PARAMETER RANGES ==="
input int      InpFastMA_Start = 8;            // Fast MA start
input int      InpFastMA_End = 20;             // Fast MA end
input int      InpFastMA_Step = 2;             // Fast MA step
input int      InpSlowMA_Start = 20;           // Slow MA start
input int      InpSlowMA_End = 40;             // Slow MA end
input int      InpSlowMA_Step = 5;             // Slow MA step
input int      InpRSI_Start = 10;              // RSI start
input int      InpRSI_End = 20;                // RSI end
input int      InpRSI_Step = 2;                // RSI step
input double   InpRisk_Start = 1.0;            // Risk start (%)
input double   InpRisk_End = 5.0;              // Risk end (%)
input double   InpRisk_Step = 0.5;             // Risk step (%)

input group "=== OPTIMIZATION CRITERIA ==="
input bool     InpOptimizeProfit = true;       // Optimize for profit
input bool     InpOptimizeProfitFactor = true; // Optimize for profit factor
input bool     InpOptimizeSharpe = true;       // Optimize for Sharpe ratio
input double   InpMaxDrawdown = 20.0;          // Max acceptable drawdown (%)
input double   InpMinTrades = 50;              // Minimum number of trades

//--- Optimization result structure
struct OptimizationResult {
    // Parameters
    int fast_ma;
    int slow_ma;
    int rsi_period;
    double risk_percent;
    
    // Results
    double net_profit;
    double profit_factor;
    double sharpe_ratio;
    double max_drawdown;
    double win_rate;
    int total_trades;
    double score;
};

//--- Global variables
OptimizationResult g_results[];
int g_total_combinations;
int g_current_combination;

//+------------------------------------------------------------------+
//| Script program start function                                    |
//+------------------------------------------------------------------+
void OnStart()
{
    Print("Starting Strategy Optimization...");
    
    // Calculate total combinations
    int fast_ma_count = (InpFastMA_End - InpFastMA_Start) / InpFastMA_Step + 1;
    int slow_ma_count = (InpSlowMA_End - InpSlowMA_Start) / InpSlowMA_Step + 1;
    int rsi_count = (InpRSI_End - InpRSI_Start) / InpRSI_Step + 1;
    int risk_count = (int)((InpRisk_End - InpRisk_Start) / InpRisk_Step) + 1;
    
    g_total_combinations = fast_ma_count * slow_ma_count * rsi_count * risk_count;
    ArrayResize(g_results, g_total_combinations);
    
    Print("Total combinations to test: ", g_total_combinations);
    
    // Run optimization
    RunOptimization();
    
    // Analyze and display results
    AnalyzeResults();
    
    // Export results
    ExportResults();
    
    Print("Optimization completed!");
}

//+------------------------------------------------------------------+
//| Run optimization process                                         |
//+------------------------------------------------------------------+
void RunOptimization()
{
    g_current_combination = 0;
    
    for(int fast_ma = InpFastMA_Start; fast_ma <= InpFastMA_End; fast_ma += InpFastMA_Step) {
        for(int slow_ma = InpSlowMA_Start; slow_ma <= InpSlowMA_End; slow_ma += InpSlowMA_Step) {
            for(int rsi = InpRSI_Start; rsi <= InpRSI_End; rsi += InpRSI_Step) {
                for(double risk = InpRisk_Start; risk <= InpRisk_End; risk += InpRisk_Step) {
                    
                    // Skip invalid combinations
                    if(fast_ma >= slow_ma) continue;
                    
                    // Run backtest with current parameters
                    OptimizationResult result = RunBacktest(fast_ma, slow_ma, rsi, risk);
                    
                    // Store result
                    if(g_current_combination < ArraySize(g_results)) {
                        g_results[g_current_combination] = result;
                        g_current_combination++;
                    }
                    
                    // Progress update
                    if(g_current_combination % 100 == 0) {
                        double progress = (double)g_current_combination / g_total_combinations * 100.0;
                        Print("Progress: ", DoubleToString(progress, 1), "%");
                    }
                }
            }
        }
    }
    
    // Resize array to actual size
    ArrayResize(g_results, g_current_combination);
}

//+------------------------------------------------------------------+
//| Run backtest with specified parameters                          |
//+------------------------------------------------------------------+
OptimizationResult RunBacktest(int fast_ma, int slow_ma, int rsi_period, double risk_percent)
{
    OptimizationResult result;
    ZeroMemory(result);
    
    // Set parameters
    result.fast_ma = fast_ma;
    result.slow_ma = slow_ma;
    result.rsi_period = rsi_period;
    result.risk_percent = risk_percent;
    
    // Initialize indicators
    int macd_handle = iMACD(InpSymbol, InpTimeframe, fast_ma, slow_ma, 9, PRICE_CLOSE);
    int rsi_handle = iRSI(InpSymbol, InpTimeframe, rsi_period, PRICE_CLOSE);
    
    if(macd_handle == INVALID_HANDLE || rsi_handle == INVALID_HANDLE) {
        Print("Failed to create indicators for parameters: ", fast_ma, ", ", slow_ma, ", ", rsi_period);
        return result;
    }
    
    // Get historical data
    MqlRates rates[];
    int copied = CopyRates(InpSymbol, InpTimeframe, InpStartDate, InpEndDate, rates);
    if(copied <= 0) {
        Print("Failed to copy rates");
        IndicatorRelease(macd_handle);
        IndicatorRelease(rsi_handle);
        return result;
    }
    
    // Get indicator data
    double macd_main[], macd_signal[], rsi_values[];
    if(CopyBuffer(macd_handle, 0, InpStartDate, copied, macd_main) <= 0 ||
       CopyBuffer(macd_handle, 1, InpStartDate, copied, macd_signal) <= 0 ||
       CopyBuffer(rsi_handle, 0, InpStartDate, copied, rsi_values) <= 0) {
        Print("Failed to copy indicator buffers");
        IndicatorRelease(macd_handle);
        IndicatorRelease(rsi_handle);
        return result;
    }
    
    // Simulate trading
    SimulateTrading(rates, macd_main, macd_signal, rsi_values, risk_percent, result);
    
    // Calculate score
    result.score = CalculateScore(result);
    
    // Clean up
    IndicatorRelease(macd_handle);
    IndicatorRelease(rsi_handle);
    
    return result;
}

//+------------------------------------------------------------------+
//| Simulate trading with given parameters                          |
//+------------------------------------------------------------------+
void SimulateTrading(const MqlRates &rates[], const double &macd_main[], const double &macd_signal[], 
                    const double &rsi_values[], double risk_percent, OptimizationResult &result)
{
    double balance = InpInitialDeposit;
    double peak_balance = balance;
    double max_drawdown = 0;
    int total_trades = 0;
    int winning_trades = 0;
    double gross_profit = 0;
    double gross_loss = 0;
    
    bool in_position = false;
    bool is_buy_position = false;
    double entry_price = 0;
    double stop_loss = 0;
    double take_profit = 0;
    
    int size = ArraySize(rates);
    
    for(int i = 50; i < size - 1; i++) { // Start from bar 50 to have enough history
        
        // Check for exit conditions first
        if(in_position) {
            bool exit_trade = false;
            double exit_price = 0;
            
            if(is_buy_position) {
                // Check stop loss
                if(rates[i].low <= stop_loss) {
                    exit_trade = true;
                    exit_price = stop_loss;
                }
                // Check take profit
                else if(rates[i].high >= take_profit) {
                    exit_trade = true;
                    exit_price = take_profit;
                }
            } else {
                // Check stop loss
                if(rates[i].high >= stop_loss) {
                    exit_trade = true;
                    exit_price = stop_loss;
                }
                // Check take profit
                else if(rates[i].low <= take_profit) {
                    exit_trade = true;
                    exit_price = take_profit;
                }
            }
            
            if(exit_trade) {
                // Calculate profit/loss
                double profit = 0;
                double lot_size = CalculateLotSize(balance, risk_percent);
                double point_value = 1.0; // Simplified for EURUSD
                
                if(is_buy_position) {
                    profit = (exit_price - entry_price) * lot_size * 100000 * point_value;
                } else {
                    profit = (entry_price - exit_price) * lot_size * 100000 * point_value;
                }
                
                balance += profit;
                total_trades++;
                
                if(profit > 0) {
                    winning_trades++;
                    gross_profit += profit;
                } else {
                    gross_loss += profit;
                }
                
                // Update drawdown
                if(balance > peak_balance) {
                    peak_balance = balance;
                }
                
                double current_drawdown = (peak_balance - balance) / peak_balance * 100.0;
                if(current_drawdown > max_drawdown) {
                    max_drawdown = current_drawdown;
                }
                
                in_position = false;
            }
        }
        
        // Check for entry signals
        if(!in_position && i > 0) {
            bool buy_signal = false;
            bool sell_signal = false;
            
            // MACD crossover signals
            if(macd_main[i] > macd_signal[i] && macd_main[i-1] <= macd_signal[i-1]) {
                if(rsi_values[i] > 30 && rsi_values[i] < 70) {
                    buy_signal = true;
                }
            } else if(macd_main[i] < macd_signal[i] && macd_main[i-1] >= macd_signal[i-1]) {
                if(rsi_values[i] < 70 && rsi_values[i] > 30) {
                    sell_signal = true;
                }
            }
            
            if(buy_signal) {
                in_position = true;
                is_buy_position = true;
                entry_price = rates[i].close;
                stop_loss = entry_price - 100 * _Point;
                take_profit = entry_price + 200 * _Point;
            } else if(sell_signal) {
                in_position = true;
                is_buy_position = false;
                entry_price = rates[i].close;
                stop_loss = entry_price + 100 * _Point;
                take_profit = entry_price - 200 * _Point;
            }
        }
    }
    
    // Store results
    result.net_profit = balance - InpInitialDeposit;
    result.max_drawdown = max_drawdown;
    result.total_trades = total_trades;
    
    if(total_trades > 0) {
        result.win_rate = (double)winning_trades / total_trades * 100.0;
    }
    
    if(MathAbs(gross_loss) > 0) {
        result.profit_factor = gross_profit / MathAbs(gross_loss);
    }
    
    // Calculate simplified Sharpe ratio
    if(total_trades > 10) {
        double avg_return = result.net_profit / total_trades;
        double return_std = MathSqrt(MathAbs(avg_return * 0.5)); // Simplified
        if(return_std > 0) {
            result.sharpe_ratio = avg_return / return_std;
        }
    }
}

//+------------------------------------------------------------------+
//| Calculate lot size based on risk                                |
//+------------------------------------------------------------------+
double CalculateLotSize(double balance, double risk_percent)
{
    double risk_amount = balance * risk_percent / 100.0;
    double lot_size = risk_amount / 1000.0; // Simplified calculation
    
    // Normalize
    lot_size = MathMax(0.01, MathMin(10.0, lot_size));
    lot_size = MathRound(lot_size / 0.01) * 0.01;
    
    return lot_size;
}

//+------------------------------------------------------------------+
//| Calculate optimization score                                     |
//+------------------------------------------------------------------+
double CalculateScore(const OptimizationResult &result)
{
    double score = 0;
    
    // Filter out results that don't meet minimum criteria
    if(result.total_trades < InpMinTrades || result.max_drawdown > InpMaxDrawdown) {
        return -1000; // Very low score for invalid results
    }
    
    // Multi-objective scoring
    if(InpOptimizeProfit) {
        score += result.net_profit * 0.4; // 40% weight
    }
    
    if(InpOptimizeProfitFactor) {
        score += result.profit_factor * 100.0 * 0.3; // 30% weight
    }
    
    if(InpOptimizeSharpe) {
        score += result.sharpe_ratio * 50.0 * 0.2; // 20% weight
    }
    
    // Penalty for high drawdown
    score -= result.max_drawdown * 10.0 * 0.1; // 10% penalty weight
    
    return score;
}

//+------------------------------------------------------------------+
//| Analyze optimization results                                     |
//+------------------------------------------------------------------+
void AnalyzeResults()
{
    int size = ArraySize(g_results);
    if(size == 0) {
        Print("No results to analyze");
        return;
    }
    
    // Sort results by score
    SortResults();
    
    // Display top 10 results
    Print("=== TOP 10 OPTIMIZATION RESULTS ===");
    
    int display_count = MathMin(10, size);
    for(int i = 0; i < display_count; i++) {
        OptimizationResult result = g_results[i];
        
        Print("Rank ", i+1, ":");
        Print("  Parameters: FastMA=", result.fast_ma, ", SlowMA=", result.slow_ma, 
              ", RSI=", result.rsi_period, ", Risk=", DoubleToString(result.risk_percent, 1), "%");
        Print("  Net Profit: ", DoubleToString(result.net_profit, 2));
        Print("  Profit Factor: ", DoubleToString(result.profit_factor, 2));
        Print("  Sharpe Ratio: ", DoubleToString(result.sharpe_ratio, 2));
        Print("  Max Drawdown: ", DoubleToString(result.max_drawdown, 1), "%");
        Print("  Win Rate: ", DoubleToString(result.win_rate, 1), "%");
        Print("  Total Trades: ", result.total_trades);
        Print("  Score: ", DoubleToString(result.score, 2));
        Print("  ---");
    }
    
    // Display statistics
    Print("=== OPTIMIZATION STATISTICS ===");
    Print("Total combinations tested: ", size);
    Print("Valid results: ", CountValidResults());
    Print("Best net profit: ", DoubleToString(GetBestNetProfit(), 2));
    Print("Best profit factor: ", DoubleToString(GetBestProfitFactor(), 2));
    Print("Best Sharpe ratio: ", DoubleToString(GetBestSharpeRatio(), 2));
}

//+------------------------------------------------------------------+
//| Sort results by score                                            |
//+------------------------------------------------------------------+
void SortResults()
{
    int size = ArraySize(g_results);
    
    // Simple bubble sort (can be optimized for large datasets)
    for(int i = 0; i < size - 1; i++) {
        for(int j = 0; j < size - i - 1; j++) {
            if(g_results[j].score < g_results[j + 1].score) {
                OptimizationResult temp = g_results[j];
                g_results[j] = g_results[j + 1];
                g_results[j + 1] = temp;
            }
        }
    }
}

//+------------------------------------------------------------------+
//| Count valid results                                              |
//+------------------------------------------------------------------+
int CountValidResults()
{
    int count = 0;
    int size = ArraySize(g_results);
    
    for(int i = 0; i < size; i++) {
        if(g_results[i].total_trades >= InpMinTrades && 
           g_results[i].max_drawdown <= InpMaxDrawdown) {
            count++;
        }
    }
    
    return count;
}

//+------------------------------------------------------------------+
//| Get best net profit                                              |
//+------------------------------------------------------------------+
double GetBestNetProfit()
{
    double best = -999999;
    int size = ArraySize(g_results);
    
    for(int i = 0; i < size; i++) {
        if(g_results[i].net_profit > best) {
            best = g_results[i].net_profit;
        }
    }
    
    return best;
}

//+------------------------------------------------------------------+
//| Get best profit factor                                           |
//+------------------------------------------------------------------+
double GetBestProfitFactor()
{
    double best = 0;
    int size = ArraySize(g_results);
    
    for(int i = 0; i < size; i++) {
        if(g_results[i].profit_factor > best) {
            best = g_results[i].profit_factor;
        }
    }
    
    return best;
}

//+------------------------------------------------------------------+
//| Get best Sharpe ratio                                            |
//+------------------------------------------------------------------+
double GetBestSharpeRatio()
{
    double best = -999;
    int size = ArraySize(g_results);
    
    for(int i = 0; i < size; i++) {
        if(g_results[i].sharpe_ratio > best) {
            best = g_results[i].sharpe_ratio;
        }
    }
    
    return best;
}

//+------------------------------------------------------------------+
//| Export results to CSV file                                       |
//+------------------------------------------------------------------+
void ExportResults()
{
    string filename = "optimization_results_" + TimeToString(TimeCurrent(), TIME_DATE) + ".csv";
    int file_handle = FileOpen(filename, FILE_WRITE | FILE_CSV);
    
    if(file_handle == INVALID_HANDLE) {
        Print("Failed to create export file: ", filename);
        return;
    }
    
    // Write header
    FileWrite(file_handle, "Rank", "FastMA", "SlowMA", "RSI", "Risk%", "NetProfit", 
              "ProfitFactor", "SharpeRatio", "MaxDrawdown%", "WinRate%", "TotalTrades", "Score");
    
    // Write data
    int size = ArraySize(g_results);
    for(int i = 0; i < size; i++) {
        OptimizationResult result = g_results[i];
        
        FileWrite(file_handle, 
                  i + 1,
                  result.fast_ma,
                  result.slow_ma,
                  result.rsi_period,
                  DoubleToString(result.risk_percent, 1),
                  DoubleToString(result.net_profit, 2),
                  DoubleToString(result.profit_factor, 2),
                  DoubleToString(result.sharpe_ratio, 2),
                  DoubleToString(result.max_drawdown, 1),
                  DoubleToString(result.win_rate, 1),
                  result.total_trades,
                  DoubleToString(result.score, 2));
    }
    
    FileClose(file_handle);
    Print("Results exported to: ", filename);
}

//+------------------------------------------------------------------+