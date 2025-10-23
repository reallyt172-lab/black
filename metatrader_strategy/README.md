# ProfitMaximizer MetaTrader Strategy

## 🚀 Overview

The **ProfitMaximizer** is a comprehensive MetaTrader 5 Expert Advisor designed to deliver consistent profits through advanced algorithmic trading strategies. This system combines multiple technical indicators, sophisticated risk management, and performance optimization to maximize trading efficiency and profitability.

## ✨ Key Features

### 🎯 Core Trading Strategy
- **Multi-Indicator Signal Generation**: Combines MACD, RSI, Stochastic, CCI, ADX, and Bollinger Bands
- **Multi-Timeframe Analysis**: Analyzes higher timeframes for trend confirmation
- **Dynamic Signal Strength**: Adjustable signal strength thresholds for precision
- **Trend Filtering**: Built-in trend filters to avoid counter-trend trades
- **Volume Confirmation**: Volume-based trade validation

### 💰 Advanced Money Management
- **Risk-Based Position Sizing**: Calculates lot sizes based on account risk percentage
- **Kelly Criterion**: Optimal position sizing based on historical performance
- **Portfolio Heat Management**: Monitors total portfolio risk exposure
- **Dynamic Risk Adjustment**: Adapts position sizes based on market volatility
- **Martingale/Anti-Martingale**: Optional progressive position sizing strategies

### 📊 Performance Tracking
- **Real-Time Metrics**: Live performance statistics and risk metrics
- **Advanced Analytics**: Sharpe ratio, Sortino ratio, Calmar ratio, VaR, CVaR
- **Drawdown Analysis**: Comprehensive drawdown tracking and recovery metrics
- **Equity Curve Monitoring**: Real-time equity curve analysis
- **Trade Sequence Analysis**: Consecutive wins/losses tracking

### 🛡️ Risk Management
- **Stop Loss & Take Profit**: Automatic SL/TP placement with optimal ratios
- **Trailing Stop**: Dynamic trailing stop for profit protection
- **Breakeven Management**: Automatic breakeven adjustment
- **Daily Limits**: Maximum daily loss/profit limits
- **Time Filters**: Trading hour restrictions and session management

## 📁 File Structure

```
metatrader_strategy/
├── experts/
│   └── ProfitMaximizer_EA.mq5          # Main Expert Advisor
├── indicators/
│   └── ProfitSignal_Indicator.mq5      # Custom signal indicator
├── includes/
│   ├── MoneyManagement.mqh             # Money management class
│   └── PerformanceTracker.mqh          # Performance tracking class
├── libraries/
├── scripts/
├── templates/
└── README.md                           # This documentation
```

## 🔧 Installation

### Prerequisites
- MetaTrader 5 platform
- MQL5 compiler
- Minimum account balance: $1000 (recommended)

### Installation Steps

1. **Download Files**: Copy all files to your MetaTrader 5 data folder:
   ```
   MT5_Data_Folder/MQL5/Experts/ProfitMaximizer_EA.mq5
   MT5_Data_Folder/MQL5/Indicators/ProfitSignal_Indicator.mq5
   MT5_Data_Folder/MQL5/Include/MoneyManagement.mqh
   MT5_Data_Folder/MQL5/Include/PerformanceTracker.mqh
   ```

2. **Compile**: Open MetaEditor and compile all files:
   - ProfitMaximizer_EA.mq5
   - ProfitSignal_Indicator.mq5

3. **Attach to Chart**: 
   - Open a chart (recommended: EURUSD, H1)
   - Drag ProfitMaximizer_EA from Navigator to chart
   - Configure parameters (see Configuration section)

## ⚙️ Configuration

### Trading Settings
| Parameter | Default | Description |
|-----------|---------|-------------|
| `InpLotSize` | 0.01 | Base lot size (if money management disabled) |
| `InpMagicNumber` | 123456 | Unique identifier for trades |
| `InpStopLoss` | 100 | Stop loss in points |
| `InpTakeProfit` | 200 | Take profit in points |
| `InpUseTrailingStop` | true | Enable trailing stop |
| `InpTrailingStop` | 50 | Trailing stop distance (points) |
| `InpTrailingStep` | 10 | Trailing step (points) |

### Risk Management
| Parameter | Default | Description |
|-----------|---------|-------------|
| `InpRiskPercent` | 2.0 | Risk per trade (% of balance) |
| `InpMaxDailyLoss` | 5.0 | Maximum daily loss (%) |
| `InpMaxDailyProfit` | 10.0 | Maximum daily profit (%) |
| `InpUseMoneyManagement` | true | Enable advanced money management |

### Strategy Settings
| Parameter | Default | Description |
|-----------|---------|-------------|
| `InpFastMA` | 12 | Fast moving average period |
| `InpSlowMA` | 26 | Slow moving average period |
| `InpSignalMA` | 9 | Signal line period |
| `InpRSIPeriod` | 14 | RSI calculation period |
| `InpRSIOverbought` | 70 | RSI overbought level |
| `InpRSIOversold` | 30 | RSI oversold level |

### Time Filters
| Parameter | Default | Description |
|-----------|---------|-------------|
| `InpUseTimeFilter` | true | Enable time-based filtering |
| `InpStartHour` | 8 | Start trading hour (server time) |
| `InpEndHour` | 18 | End trading hour (server time) |
| `InpTradeFriday` | false | Allow trading on Friday |

### Optimization
| Parameter | Default | Description |
|-----------|---------|-------------|
| `InpUseMultiTimeframe` | true | Enable multi-timeframe analysis |
| `InpUseTrendFilter` | true | Enable trend filtering |
| `InpMinProfitRatio` | 2.0 | Minimum risk:reward ratio |

## 📈 Strategy Logic

### Signal Generation Process

1. **Technical Analysis**:
   - MACD crossover signals
   - RSI momentum confirmation
   - Stochastic oscillator validation
   - CCI trend strength
   - ADX directional movement
   - Bollinger Bands volatility analysis

2. **Multi-Timeframe Confirmation**:
   - Higher timeframe trend analysis
   - Cross-timeframe signal validation
   - Trend strength assessment

3. **Signal Strength Calculation**:
   - Weighted scoring system
   - Multiple indicator consensus
   - Dynamic threshold adjustment

4. **Risk Assessment**:
   - Volatility-adjusted position sizing
   - Portfolio heat calculation
   - Risk:reward ratio validation

### Entry Conditions

#### Buy Signal
- MACD line crosses above signal line
- RSI between oversold and overbought levels
- Price above Bollinger Bands lower band
- Fast MA above slow MA
- Higher timeframe bullish confirmation
- Adequate signal strength (≥ threshold)

#### Sell Signal
- MACD line crosses below signal line
- RSI between overbought and oversold levels
- Price below Bollinger Bands upper band
- Fast MA below slow MA
- Higher timeframe bearish confirmation
- Adequate signal strength (≥ threshold)

### Exit Conditions

#### Profit Taking
- Take profit level reached
- Trailing stop triggered
- Daily profit target achieved

#### Loss Limitation
- Stop loss level reached
- Daily loss limit reached
- Maximum drawdown exceeded

## 📊 Performance Metrics

### Key Performance Indicators (KPIs)

#### Profitability Metrics
- **Net Profit**: Total profit/loss
- **Profit Factor**: Gross profit / Gross loss
- **Expected Payoff**: Average expected return per trade
- **Return on Account**: Annual return percentage
- **Win Rate**: Percentage of winning trades

#### Risk Metrics
- **Maximum Drawdown**: Largest peak-to-valley decline
- **Current Drawdown**: Current decline from peak
- **Sharpe Ratio**: Risk-adjusted return measure
- **Sortino Ratio**: Downside risk-adjusted return
- **Calmar Ratio**: Annual return / Maximum drawdown

#### Advanced Analytics
- **Value at Risk (VaR)**: Potential loss at 95% confidence
- **Conditional VaR (CVaR)**: Expected loss beyond VaR
- **Ulcer Index**: Drawdown-based risk measure
- **Sterling Ratio**: Risk-adjusted performance metric

### Real-Time Dashboard

The EA displays a live performance dashboard showing:
- Current balance and equity
- Daily P&L and percentage
- Total trades and win rate
- Current drawdown
- Profit factor
- Trading status (Active/Paused)

## 🎛️ Money Management Strategies

### 1. Fixed Fractional
- Risk fixed percentage of account per trade
- Automatic lot size calculation
- Balance-based position sizing

### 2. Kelly Criterion
- Optimal position sizing based on historical performance
- Maximizes long-term growth rate
- Adapts to changing market conditions

### 3. Volatility Adjustment
- ATR-based position sizing
- Reduces size in high volatility
- Increases size in low volatility

### 4. Portfolio Heat Management
- Monitors total portfolio risk
- Prevents over-leveraging
- Maintains risk within acceptable limits

## 🚨 Risk Management Features

### Position-Level Risk
- **Stop Loss**: Automatic placement based on volatility
- **Take Profit**: Optimal profit targets using risk:reward ratios
- **Trailing Stop**: Dynamic profit protection
- **Breakeven**: Automatic breakeven adjustment

### Account-Level Risk
- **Daily Limits**: Maximum daily loss/profit thresholds
- **Drawdown Limits**: Maximum acceptable drawdown
- **Portfolio Heat**: Total risk exposure monitoring
- **Margin Management**: Prevents over-leveraging

### Time-Based Risk
- **Trading Hours**: Restricted trading sessions
- **News Avoidance**: Optional news event filtering
- **Weekend Gaps**: Friday trading restrictions

## 🔍 Optimization Guidelines

### Parameter Optimization

#### Recommended Optimization Ranges
| Parameter | Min | Max | Step |
|-----------|-----|-----|------|
| `InpFastMA` | 8 | 20 | 2 |
| `InpSlowMA` | 20 | 40 | 5 |
| `InpRSIPeriod` | 10 | 20 | 2 |
| `InpStopLoss` | 50 | 200 | 25 |
| `InpTakeProfit` | 100 | 400 | 50 |
| `InpRiskPercent` | 1.0 | 5.0 | 0.5 |

#### Optimization Criteria
- **Primary**: Net Profit
- **Secondary**: Profit Factor
- **Risk Filter**: Maximum Drawdown < 20%
- **Stability**: Sharpe Ratio > 1.0

### Backtesting Recommendations

#### Data Requirements
- **Timeframe**: H1 (1-hour charts)
- **History**: Minimum 2 years
- **Quality**: 99% modeling quality
- **Spread**: Variable spread modeling

#### Test Conditions
- **Initial Deposit**: $10,000
- **Leverage**: 1:100
- **Commission**: Include real commission costs
- **Slippage**: 3 points average

## 📋 Best Practices

### 1. Account Setup
- Use ECN/STP brokers for best execution
- Ensure low spreads and fast execution
- Maintain adequate margin levels
- Monitor broker reliability

### 2. Risk Management
- Never risk more than 2% per trade
- Set daily loss limits at 5% maximum
- Monitor drawdown levels regularly
- Use proper position sizing

### 3. Performance Monitoring
- Review performance weekly
- Analyze trade statistics monthly
- Adjust parameters based on market conditions
- Keep detailed trading logs

### 4. Market Conditions
- Perform better in trending markets
- May struggle in ranging/choppy conditions
- Consider market volatility levels
- Adapt to changing market regimes

## 🔧 Troubleshooting

### Common Issues

#### EA Not Trading
1. Check trading permissions in EA settings
2. Verify account has sufficient margin
3. Ensure market is open during trading hours
4. Check if daily limits have been reached

#### Poor Performance
1. Optimize parameters for current market conditions
2. Check spread costs and execution quality
3. Verify signal strength thresholds
4. Review risk management settings

#### High Drawdown
1. Reduce risk per trade percentage
2. Tighten stop loss levels
3. Increase signal strength requirements
4. Enable additional filters

### Error Codes
| Code | Description | Solution |
|------|-------------|----------|
| 4051 | Invalid function parameter | Check input parameters |
| 4108 | Invalid ticket | Verify trade execution |
| 4109 | Trading not allowed | Enable trading permissions |
| 4110 | Longs not allowed | Check symbol trading rules |

## 📞 Support & Updates

### Documentation
- Complete MQL5 source code included
- Detailed comments in all files
- Parameter descriptions and ranges
- Performance optimization guides

### Community
- Regular updates and improvements
- Bug fixes and enhancements
- Performance optimization tips
- Trading strategy discussions

## ⚖️ Disclaimer

**Risk Warning**: Trading foreign exchange and CFDs involves significant risk and may not be suitable for all investors. Past performance is not indicative of future results. The ProfitMaximizer EA is a trading tool and does not guarantee profits. Users should:

- Understand the risks involved in forex trading
- Test thoroughly on demo accounts before live trading
- Use appropriate risk management settings
- Monitor performance regularly
- Seek professional advice if needed

**No Warranty**: This software is provided "as is" without warranty of any kind. The developers are not responsible for any losses incurred through the use of this EA.

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

---

**Version**: 1.0.0  
**Last Updated**: 2024  
**Compatibility**: MetaTrader 5 Build 3000+  
**Minimum Deposit**: $1,000 USD  
**Recommended Timeframe**: H1  
**Best Pairs**: EURUSD, GBPUSD, USDJPY, AUDUSD  

---

*For technical support and updates, please refer to the official documentation or contact the development team.*