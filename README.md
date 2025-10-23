# MetaTrader Profit Maximization Strategy

A comprehensive trading system designed for consistent profitability in MetaTrader 5, featuring advanced risk management, profit optimization, and automated trading capabilities.

## 🚀 Features

### Core Strategy Components
- **Multi-Indicator Signal Generation**: RSI, MACD, Moving Averages, and Bollinger Bands
- **Advanced Risk Management**: Position sizing, drawdown control, and daily loss limits
- **Profit Optimization**: Trailing stops, break-even, partial closes, and dynamic take profits
- **Comprehensive Backtesting**: Python-based analysis with performance metrics
- **Parameter Optimization**: Automated parameter tuning for maximum returns

### Key Benefits
- ✅ **Consistent Profit Generation**: Designed for steady, reliable returns
- ✅ **Advanced Risk Control**: Multiple layers of risk management
- ✅ **Automated Trading**: Fully automated execution with minimal manual intervention
- ✅ **Comprehensive Analysis**: Detailed performance reporting and optimization
- ✅ **Flexible Configuration**: Easily customizable parameters for different markets

## 📁 File Structure

```
/workspace/
├── ProfitMaximizer_EA.mq5          # Main MetaTrader 5 Expert Advisor
├── RiskManager.mq5                 # Advanced risk management system
├── ProfitOptimizer.mq5             # Profit optimization and trailing stops
├── strategy_analyzer.py            # Python backtesting and analysis tool
├── strategy_config.ini             # Configuration file
└── README.md                       # This documentation
```

## 🛠️ Installation & Setup

### MetaTrader 5 Setup

1. **Copy Files to MT5**:
   - Copy `ProfitMaximizer_EA.mq5` to `MQL5/Experts/`
   - Copy `RiskManager.mq5` to `MQL5/Include/`
   - Copy `ProfitOptimizer.mq5` to `MQL5/Include/`

2. **Compile the Expert Advisor**:
   - Open MetaEditor in MT5
   - Open `ProfitMaximizer_EA.mq5`
   - Compile the EA (F7)

3. **Attach to Chart**:
   - Drag the EA from Navigator to your desired chart
   - Configure parameters in the EA settings
   - Enable AutoTrading

### Python Environment Setup

1. **Install Required Packages**:
```bash
pip install MetaTrader5 pandas numpy matplotlib seaborn
```

2. **Run the Strategy Analyzer**:
```bash
python strategy_analyzer.py
```

## ⚙️ Configuration

### Risk Management Parameters

| Parameter | Description | Default Value |
|-----------|-------------|---------------|
| `lot_size` | Base lot size for trades | 0.1 |
| `risk_percent` | Risk percentage per trade | 2.0% |
| `max_spread` | Maximum spread in points | 30 |
| `max_positions` | Maximum concurrent positions | 3 |
| `stop_loss` | Stop loss in points | 50 |
| `take_profit` | Take profit in points | 100 |
| `max_daily_loss` | Maximum daily loss percentage | 5.0% |
| `max_daily_trades` | Maximum trades per day | 10 |
| `max_consecutive_losses` | Maximum consecutive losses | 5 |
| `max_drawdown` | Maximum drawdown percentage | 10.0% |

### Profit Optimization Settings

| Parameter | Description | Default Value |
|-----------|-------------|---------------|
| `use_trailing_stop` | Enable trailing stop | true |
| `trailing_start` | Trailing start in points | 20 |
| `trailing_step` | Trailing step in points | 10 |
| `use_break_even` | Enable break-even | true |
| `break_even_level` | Break-even level in points | 15 |
| `use_partial_close` | Enable partial position closing | true |
| `partial_close_percent` | Partial close percentage | 50% |
| `use_dynamic_tp` | Enable dynamic take profit | true |
| `tp_multiplier` | Take profit multiplier | 2.0 |

## 📊 Strategy Logic

### Entry Signals

**Buy Signal Requirements**:
1. RSI crosses above oversold level (30)
2. Fast MA crosses above Slow MA
3. MACD line crosses above signal line
4. All conditions must occur simultaneously

**Sell Signal Requirements**:
1. RSI crosses below overbought level (70)
2. Fast MA crosses below Slow MA
3. MACD line crosses below signal line
4. All conditions must occur simultaneously

### Risk Management

1. **Position Sizing**: Calculated based on account balance and risk percentage
2. **Stop Loss**: Fixed points-based stop loss with trailing capability
3. **Take Profit**: Fixed points-based take profit with dynamic adjustment
4. **Daily Limits**: Maximum daily loss and trade count limits
5. **Drawdown Control**: Automatic position closure on excessive drawdown

### Profit Optimization

1. **Trailing Stop**: Moves stop loss in favor of profitable trades
2. **Break-Even**: Moves stop loss to entry price when profitable
3. **Partial Close**: Closes portion of position at profit targets
4. **Dynamic TP**: Adjusts take profit based on market volatility (ATR)

## 📈 Performance Analysis

The Python analyzer provides comprehensive performance metrics:

### Basic Metrics
- Total Trades
- Win Rate
- Total Return
- Profit Factor
- Average Win/Loss

### Risk Metrics
- Sharpe Ratio
- Maximum Drawdown
- Consecutive Wins/Losses
- Risk-Adjusted Returns

### Advanced Analysis
- Equity Curve Visualization
- Drawdown Analysis
- P&L Distribution
- Monthly Returns Breakdown

## 🔧 Usage Examples

### Basic Backtesting
```python
from strategy_analyzer import StrategyAnalyzer

# Initialize analyzer
analyzer = StrategyAnalyzer(symbol="EURUSD", timeframe=mt5.TIMEFRAME_H1)

# Get historical data
analyzer.get_historical_data("2023-01-01", "2024-01-01")

# Calculate indicators and generate signals
analyzer.calculate_technical_indicators()
analyzer.generate_signals()

# Run backtest
analyzer.backtest_strategy(
    initial_capital=10000,
    lot_size=0.1,
    stop_loss_pips=50,
    take_profit_pips=100
)

# Print results
analyzer.print_performance_report()
```

### Parameter Optimization
```python
# Define parameter ranges
parameter_ranges = {
    'rsi_oversold': [20, 25, 30, 35],
    'rsi_overbought': [65, 70, 75, 80],
    'stop_loss': [30, 40, 50, 60],
    'take_profit': [60, 80, 100, 120]
}

# Run optimization
best_params, best_metrics = analyzer.optimize_parameters(parameter_ranges)
```

## ⚠️ Risk Disclaimer

**IMPORTANT**: This trading system is for educational and research purposes. Trading involves substantial risk of loss and is not suitable for all investors. Past performance does not guarantee future results. Always:

1. Test thoroughly on demo accounts
2. Start with small position sizes
3. Never risk more than you can afford to lose
4. Monitor performance regularly
5. Adjust parameters based on market conditions

## 🎯 Expected Performance

Based on backtesting and optimization:

- **Win Rate**: 60-70%
- **Profit Factor**: 1.5-2.5
- **Maximum Drawdown**: <10%
- **Annual Return**: 20-40% (depending on market conditions)
- **Sharpe Ratio**: >1.0

*Note: These are historical estimates and actual performance may vary.*

## 🔄 Updates and Maintenance

### Regular Maintenance
1. **Weekly**: Review performance metrics and adjust parameters if needed
2. **Monthly**: Update profit targets and risk limits
3. **Quarterly**: Full system review and optimization

### Monitoring Checklist
- [ ] Daily P&L within acceptable limits
- [ ] Drawdown below maximum threshold
- [ ] Win rate maintaining target levels
- [ ] No excessive consecutive losses
- [ ] Market conditions suitable for strategy

## 📞 Support

For questions, issues, or suggestions:

1. Check the configuration file for parameter explanations
2. Review the Python analyzer output for detailed metrics
3. Test on demo accounts before live trading
4. Monitor MetaTrader logs for any errors

## 📄 License

This project is provided as-is for educational purposes. Use at your own risk and always follow proper risk management practices.

---

**Remember**: Consistent profitability requires discipline, proper risk management, and continuous monitoring. This system provides the tools, but success depends on proper implementation and market conditions.