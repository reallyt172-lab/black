//+------------------------------------------------------------------+
//|                                      ProfitSignal_Indicator.mq5 |
//|                        Copyright 2024, MetaQuotes Software Corp. |
//|                                             https://www.mql5.com |
//+------------------------------------------------------------------+
#property copyright "Copyright 2024, MetaQuotes Software Corp."
#property link      "https://www.mql5.com"
#property version   "1.00"
#property indicator_separate_window
#property indicator_buffers 6
#property indicator_plots   6

//--- Plot properties
#property indicator_label1  "Buy Signal"
#property indicator_type1   DRAW_ARROW
#property indicator_color1  clrLime
#property indicator_style1  STYLE_SOLID
#property indicator_width1  2

#property indicator_label2  "Sell Signal"
#property indicator_type2   DRAW_ARROW
#property indicator_color2  clrRed
#property indicator_style2  STYLE_SOLID
#property indicator_width2  2

#property indicator_label3  "Trend Strength"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrBlue
#property indicator_style3  STYLE_SOLID
#property indicator_width3  1

#property indicator_label4  "Momentum"
#property indicator_type4   DRAW_LINE
#property indicator_color4  clrOrange
#property indicator_style4  STYLE_SOLID
#property indicator_width4  1

#property indicator_label5  "Volume Strength"
#property indicator_type5   DRAW_LINE
#property indicator_color5  clrPurple
#property indicator_style5  STYLE_SOLID
#property indicator_width5  1

#property indicator_label6  "Market Sentiment"
#property indicator_type6   DRAW_LINE
#property indicator_color6  clrGold
#property indicator_style6  STYLE_SOLID
#property indicator_width6  1

//--- Input parameters
input group "=== SIGNAL SETTINGS ==="
input int      InpFastMA = 12;              // Fast MA period
input int      InpSlowMA = 26;              // Slow MA period
input int      InpSignalMA = 9;             // Signal MA period
input int      InpRSIPeriod = 14;           // RSI period
input int      InpStochPeriod = 14;         // Stochastic period
input int      InpCCIPeriod = 20;           // CCI period
input int      InpADXPeriod = 14;           // ADX period

input group "=== FILTER SETTINGS ==="
input double   InpTrendThreshold = 25.0;    // Trend strength threshold
input double   InpMomentumThreshold = 50.0; // Momentum threshold
input double   InpVolumeThreshold = 1.5;    // Volume strength threshold
input bool     InpUseVolumeFilter = true;   // Use volume filter
input bool     InpUseNoiseFilter = true;    // Use noise filter

input group "=== OPTIMIZATION ==="
input int      InpLookbackPeriod = 100;     // Lookback period for optimization
input double   InpSignalStrength = 0.7;     // Minimum signal strength (0-1)
input bool     InpUseDynamicLevels = true;  // Use dynamic overbought/oversold levels

//--- Indicator buffers
double BuySignalBuffer[];
double SellSignalBuffer[];
double TrendStrengthBuffer[];
double MomentumBuffer[];
double VolumeStrengthBuffer[];
double MarketSentimentBuffer[];

//--- Global variables
int    g_macd_handle;
int    g_rsi_handle;
int    g_stoch_handle;
int    g_cci_handle;
int    g_adx_handle;
int    g_volume_handle;
int    g_atr_handle;

double g_macd_main[];
double g_macd_signal[];
double g_rsi_values[];
double g_stoch_main[];
double g_stoch_signal[];
double g_cci_values[];
double g_adx_main[];
double g_adx_plus[];
double g_adx_minus[];
double g_volume_values[];
double g_atr_values[];

//--- Dynamic levels
double g_dynamic_overbought = 70.0;
double g_dynamic_oversold = 30.0;

//+------------------------------------------------------------------+
//| Custom indicator initialization function                         |
//+------------------------------------------------------------------+
int OnInit()
{
    //--- Set indicator buffers
    SetIndexBuffer(0, BuySignalBuffer, INDICATOR_DATA);
    SetIndexBuffer(1, SellSignalBuffer, INDICATOR_DATA);
    SetIndexBuffer(2, TrendStrengthBuffer, INDICATOR_DATA);
    SetIndexBuffer(3, MomentumBuffer, INDICATOR_DATA);
    SetIndexBuffer(4, VolumeStrengthBuffer, INDICATOR_DATA);
    SetIndexBuffer(5, MarketSentimentBuffer, INDICATOR_DATA);
    
    //--- Set arrow codes
    PlotIndexSetInteger(0, PLOT_ARROW, 233);  // Up arrow
    PlotIndexSetInteger(1, PLOT_ARROW, 234);  // Down arrow
    
    //--- Set empty values
    PlotIndexSetDouble(0, PLOT_EMPTY_VALUE, EMPTY_VALUE);
    PlotIndexSetDouble(1, PLOT_EMPTY_VALUE, EMPTY_VALUE);
    PlotIndexSetDouble(2, PLOT_EMPTY_VALUE, EMPTY_VALUE);
    PlotIndexSetDouble(3, PLOT_EMPTY_VALUE, EMPTY_VALUE);
    PlotIndexSetDouble(4, PLOT_EMPTY_VALUE, EMPTY_VALUE);
    PlotIndexSetDouble(5, PLOT_EMPTY_VALUE, EMPTY_VALUE);
    
    //--- Initialize indicators
    if(!InitializeIndicators()) {
        Print("Failed to initialize indicators");
        return INIT_FAILED;
    }
    
    //--- Set indicator name
    IndicatorSetString(INDICATOR_SHORTNAME, "ProfitSignal");
    
    //--- Set precision
    IndicatorSetInteger(INDICATOR_DIGITS, 2);
    
    Print("ProfitSignal Indicator initialized successfully");
    return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
//| Initialize all required indicators                               |
//+------------------------------------------------------------------+
bool InitializeIndicators()
{
    //--- MACD
    g_macd_handle = iMACD(_Symbol, _Period, InpFastMA, InpSlowMA, InpSignalMA, PRICE_CLOSE);
    if(g_macd_handle == INVALID_HANDLE) {
        Print("Failed to create MACD indicator");
        return false;
    }
    
    //--- RSI
    g_rsi_handle = iRSI(_Symbol, _Period, InpRSIPeriod, PRICE_CLOSE);
    if(g_rsi_handle == INVALID_HANDLE) {
        Print("Failed to create RSI indicator");
        return false;
    }
    
    //--- Stochastic
    g_stoch_handle = iStochastic(_Symbol, _Period, InpStochPeriod, 3, 3, MODE_SMA, STO_LOWHIGH);
    if(g_stoch_handle == INVALID_HANDLE) {
        Print("Failed to create Stochastic indicator");
        return false;
    }
    
    //--- CCI
    g_cci_handle = iCCI(_Symbol, _Period, InpCCIPeriod, PRICE_TYPICAL);
    if(g_cci_handle == INVALID_HANDLE) {
        Print("Failed to create CCI indicator");
        return false;
    }
    
    //--- ADX
    g_adx_handle = iADX(_Symbol, _Period, InpADXPeriod);
    if(g_adx_handle == INVALID_HANDLE) {
        Print("Failed to create ADX indicator");
        return false;
    }
    
    //--- Volume
    g_volume_handle = iVolumes(_Symbol, _Period, VOLUME_TICK);
    if(g_volume_handle == INVALID_HANDLE) {
        Print("Failed to create Volume indicator");
        return false;
    }
    
    //--- ATR
    g_atr_handle = iATR(_Symbol, _Period, 14);
    if(g_atr_handle == INVALID_HANDLE) {
        Print("Failed to create ATR indicator");
        return false;
    }
    
    //--- Resize arrays
    ArraySetAsSeries(g_macd_main, true);
    ArraySetAsSeries(g_macd_signal, true);
    ArraySetAsSeries(g_rsi_values, true);
    ArraySetAsSeries(g_stoch_main, true);
    ArraySetAsSeries(g_stoch_signal, true);
    ArraySetAsSeries(g_cci_values, true);
    ArraySetAsSeries(g_adx_main, true);
    ArraySetAsSeries(g_adx_plus, true);
    ArraySetAsSeries(g_adx_minus, true);
    ArraySetAsSeries(g_volume_values, true);
    ArraySetAsSeries(g_atr_values, true);
    
    return true;
}

//+------------------------------------------------------------------+
//| Custom indicator iteration function                              |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
    //--- Check for minimum bars
    if(rates_total < InpLookbackPeriod) return 0;
    
    //--- Get indicator data
    if(!GetIndicatorData(rates_total)) return 0;
    
    //--- Calculate dynamic levels if enabled
    if(InpUseDynamicLevels) {
        CalculateDynamicLevels(rates_total);
    }
    
    //--- Calculate signals
    int start = MathMax(prev_calculated - 1, InpLookbackPeriod);
    
    for(int i = start; i < rates_total; i++) {
        //--- Initialize buffers
        BuySignalBuffer[i] = EMPTY_VALUE;
        SellSignalBuffer[i] = EMPTY_VALUE;
        
        //--- Calculate trend strength
        TrendStrengthBuffer[i] = CalculateTrendStrength(i);
        
        //--- Calculate momentum
        MomentumBuffer[i] = CalculateMomentum(i);
        
        //--- Calculate volume strength
        VolumeStrengthBuffer[i] = CalculateVolumeStrength(i);
        
        //--- Calculate market sentiment
        MarketSentimentBuffer[i] = CalculateMarketSentiment(i);
        
        //--- Generate signals
        GenerateSignals(i, close);
    }
    
    return rates_total;
}

//+------------------------------------------------------------------+
//| Get data from all indicators                                     |
//+------------------------------------------------------------------+
bool GetIndicatorData(int rates_total)
{
    //--- MACD
    if(CopyBuffer(g_macd_handle, 0, 0, rates_total, g_macd_main) <= 0) return false;
    if(CopyBuffer(g_macd_handle, 1, 0, rates_total, g_macd_signal) <= 0) return false;
    
    //--- RSI
    if(CopyBuffer(g_rsi_handle, 0, 0, rates_total, g_rsi_values) <= 0) return false;
    
    //--- Stochastic
    if(CopyBuffer(g_stoch_handle, 0, 0, rates_total, g_stoch_main) <= 0) return false;
    if(CopyBuffer(g_stoch_handle, 1, 0, rates_total, g_stoch_signal) <= 0) return false;
    
    //--- CCI
    if(CopyBuffer(g_cci_handle, 0, 0, rates_total, g_cci_values) <= 0) return false;
    
    //--- ADX
    if(CopyBuffer(g_adx_handle, 0, 0, rates_total, g_adx_main) <= 0) return false;
    if(CopyBuffer(g_adx_handle, 1, 0, rates_total, g_adx_plus) <= 0) return false;
    if(CopyBuffer(g_adx_handle, 2, 0, rates_total, g_adx_minus) <= 0) return false;
    
    //--- Volume
    if(CopyBuffer(g_volume_handle, 0, 0, rates_total, g_volume_values) <= 0) return false;
    
    //--- ATR
    if(CopyBuffer(g_atr_handle, 0, 0, rates_total, g_atr_values) <= 0) return false;
    
    return true;
}

//+------------------------------------------------------------------+
//| Calculate dynamic overbought/oversold levels                    |
//+------------------------------------------------------------------+
void CalculateDynamicLevels(int rates_total)
{
    if(rates_total < InpLookbackPeriod) return;
    
    //--- Calculate average RSI levels over lookback period
    double rsi_sum = 0;
    double rsi_high = 0;
    double rsi_low = 100;
    
    for(int i = 0; i < InpLookbackPeriod; i++) {
        double rsi = g_rsi_values[i];
        rsi_sum += rsi;
        if(rsi > rsi_high) rsi_high = rsi;
        if(rsi < rsi_low) rsi_low = rsi;
    }
    
    double rsi_avg = rsi_sum / InpLookbackPeriod;
    double rsi_range = rsi_high - rsi_low;
    
    //--- Adjust dynamic levels based on market volatility
    g_dynamic_overbought = rsi_avg + (rsi_range * 0.3);
    g_dynamic_oversold = rsi_avg - (rsi_range * 0.3);
    
    //--- Ensure levels are within reasonable bounds
    g_dynamic_overbought = MathMin(85, MathMax(65, g_dynamic_overbought));
    g_dynamic_oversold = MathMax(15, MathMin(35, g_dynamic_oversold));
}

//+------------------------------------------------------------------+
//| Calculate trend strength                                         |
//+------------------------------------------------------------------+
double CalculateTrendStrength(int index)
{
    if(index < 1) return 0;
    
    double adx = g_adx_main[index];
    double adx_prev = g_adx_main[index - 1];
    double plus_di = g_adx_plus[index];
    double minus_di = g_adx_minus[index];
    
    //--- ADX trend strength (0-100)
    double trend_strength = adx;
    
    //--- Adjust based on directional movement
    if(plus_di > minus_di) {
        trend_strength *= 1.2; // Bullish trend
    } else {
        trend_strength *= 0.8; // Bearish trend
    }
    
    //--- Consider ADX momentum
    if(adx > adx_prev) {
        trend_strength *= 1.1; // Strengthening trend
    }
    
    return MathMin(100, MathMax(0, trend_strength));
}

//+------------------------------------------------------------------+
//| Calculate momentum                                               |
//+------------------------------------------------------------------+
double CalculateMomentum(int index)
{
    if(index < 1) return 50;
    
    double rsi = g_rsi_values[index];
    double rsi_prev = g_rsi_values[index - 1];
    double macd = g_macd_main[index];
    double macd_signal = g_macd_signal[index];
    double stoch = g_stoch_main[index];
    
    //--- Combine multiple momentum indicators
    double momentum_score = 0;
    
    //--- RSI momentum (weight: 40%)
    double rsi_momentum = rsi;
    if(rsi > rsi_prev) rsi_momentum += 10; // Rising RSI
    momentum_score += rsi_momentum * 0.4;
    
    //--- MACD momentum (weight: 35%)
    double macd_momentum = 50;
    if(macd > macd_signal) macd_momentum += 25;
    if(macd > 0) macd_momentum += 15;
    momentum_score += macd_momentum * 0.35;
    
    //--- Stochastic momentum (weight: 25%)
    double stoch_momentum = stoch;
    momentum_score += stoch_momentum * 0.25;
    
    return MathMin(100, MathMax(0, momentum_score));
}

//+------------------------------------------------------------------+
//| Calculate volume strength                                        |
//+------------------------------------------------------------------+
double CalculateVolumeStrength(int index)
{
    if(index < 20) return 50;
    
    double current_volume = g_volume_values[index];
    
    //--- Calculate average volume over 20 periods
    double volume_sum = 0;
    for(int i = index; i < index + 20 && i < ArraySize(g_volume_values); i++) {
        volume_sum += g_volume_values[i];
    }
    double avg_volume = volume_sum / 20.0;
    
    //--- Calculate volume strength ratio
    double volume_ratio = current_volume / avg_volume;
    
    //--- Convert to 0-100 scale
    double volume_strength = (volume_ratio - 0.5) * 50 + 50;
    
    return MathMin(100, MathMax(0, volume_strength));
}

//+------------------------------------------------------------------+
//| Calculate market sentiment                                       |
//+------------------------------------------------------------------+
double CalculateMarketSentiment(int index)
{
    if(index < 1) return 50;
    
    double rsi = g_rsi_values[index];
    double cci = g_cci_values[index];
    double stoch = g_stoch_main[index];
    double plus_di = g_adx_plus[index];
    double minus_di = g_adx_minus[index];
    
    //--- Calculate sentiment based on multiple indicators
    double sentiment_score = 0;
    int indicator_count = 0;
    
    //--- RSI sentiment
    if(rsi > 50) sentiment_score += (rsi - 50) * 2;
    else sentiment_score -= (50 - rsi) * 2;
    indicator_count++;
    
    //--- CCI sentiment
    if(cci > 0) sentiment_score += MathMin(50, cci / 2);
    else sentiment_score += MathMax(-50, cci / 2);
    indicator_count++;
    
    //--- Stochastic sentiment
    if(stoch > 50) sentiment_score += (stoch - 50) * 2;
    else sentiment_score -= (50 - stoch) * 2;
    indicator_count++;
    
    //--- Directional movement sentiment
    if(plus_di > minus_di) sentiment_score += 25;
    else sentiment_score -= 25;
    indicator_count++;
    
    //--- Average sentiment
    double avg_sentiment = sentiment_score / indicator_count + 50;
    
    return MathMin(100, MathMax(0, avg_sentiment));
}

//+------------------------------------------------------------------+
//| Generate buy/sell signals                                        |
//+------------------------------------------------------------------+
void GenerateSignals(int index, const double &close[])
{
    if(index < 2) return;
    
    //--- Get current values
    double rsi = g_rsi_values[index];
    double rsi_prev = g_rsi_values[index - 1];
    double macd = g_macd_main[index];
    double macd_signal = g_macd_signal[index];
    double macd_prev = g_macd_main[index - 1];
    double macd_signal_prev = g_macd_signal[index - 1];
    double stoch = g_stoch_main[index];
    double stoch_signal = g_stoch_signal[index];
    double cci = g_cci_values[index];
    double adx = g_adx_main[index];
    double plus_di = g_adx_plus[index];
    double minus_di = g_adx_minus[index];
    
    double trend_strength = TrendStrengthBuffer[index];
    double momentum = MomentumBuffer[index];
    double volume_strength = VolumeStrengthBuffer[index];
    double sentiment = MarketSentimentBuffer[index];
    
    //--- Calculate signal strength
    double buy_strength = 0;
    double sell_strength = 0;
    
    //--- MACD signals
    if(macd > macd_signal && macd_prev <= macd_signal_prev) {
        buy_strength += 0.25;
    }
    if(macd < macd_signal && macd_prev >= macd_signal_prev) {
        sell_strength += 0.25;
    }
    
    //--- RSI signals
    double overbought = InpUseDynamicLevels ? g_dynamic_overbought : 70;
    double oversold = InpUseDynamicLevels ? g_dynamic_oversold : 30;
    
    if(rsi < oversold && rsi > rsi_prev) {
        buy_strength += 0.2;
    }
    if(rsi > overbought && rsi < rsi_prev) {
        sell_strength += 0.2;
    }
    
    //--- Stochastic signals
    if(stoch < 20 && stoch > stoch_signal) {
        buy_strength += 0.15;
    }
    if(stoch > 80 && stoch < stoch_signal) {
        sell_strength += 0.15;
    }
    
    //--- CCI signals
    if(cci < -100 && cci > g_cci_values[index - 1]) {
        buy_strength += 0.15;
    }
    if(cci > 100 && cci < g_cci_values[index - 1]) {
        sell_strength += 0.15;
    }
    
    //--- Trend filter
    if(trend_strength > InpTrendThreshold) {
        if(plus_di > minus_di) {
            buy_strength += 0.1;
        } else {
            sell_strength += 0.1;
        }
    }
    
    //--- Momentum filter
    if(momentum > InpMomentumThreshold) {
        buy_strength += 0.05;
    } else {
        sell_strength += 0.05;
    }
    
    //--- Volume filter
    if(InpUseVolumeFilter && volume_strength > InpVolumeThreshold * 50) {
        buy_strength += 0.05;
        sell_strength += 0.05;
    }
    
    //--- Sentiment filter
    if(sentiment > 60) {
        buy_strength += 0.05;
    } else if(sentiment < 40) {
        sell_strength += 0.05;
    }
    
    //--- Generate signals based on strength
    if(buy_strength >= InpSignalStrength && buy_strength > sell_strength) {
        BuySignalBuffer[index] = 0; // Bottom of indicator window
    }
    
    if(sell_strength >= InpSignalStrength && sell_strength > buy_strength) {
        SellSignalBuffer[index] = 100; // Top of indicator window
    }
}

//+------------------------------------------------------------------+
//| Custom indicator deinitialization function                      |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
    //--- Release indicator handles
    if(g_macd_handle != INVALID_HANDLE) IndicatorRelease(g_macd_handle);
    if(g_rsi_handle != INVALID_HANDLE) IndicatorRelease(g_rsi_handle);
    if(g_stoch_handle != INVALID_HANDLE) IndicatorRelease(g_stoch_handle);
    if(g_cci_handle != INVALID_HANDLE) IndicatorRelease(g_cci_handle);
    if(g_adx_handle != INVALID_HANDLE) IndicatorRelease(g_adx_handle);
    if(g_volume_handle != INVALID_HANDLE) IndicatorRelease(g_volume_handle);
    if(g_atr_handle != INVALID_HANDLE) IndicatorRelease(g_atr_handle);
    
    Print("ProfitSignal Indicator deinitialized");
}

//+------------------------------------------------------------------+