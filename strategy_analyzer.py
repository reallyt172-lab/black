#!/usr/bin/env python3
"""
MetaTrader Strategy Performance Analyzer
Advanced backtesting and optimization tool for consistent profit generation
"""

import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
import seaborn as sns
from datetime import datetime, timedelta
import MetaTrader5 as mt5
import warnings
warnings.filterwarnings('ignore')

class StrategyAnalyzer:
    """
    Comprehensive strategy analysis and optimization tool
    """
    
    def __init__(self, symbol="EURUSD", timeframe=mt5.TIMEFRAME_H1):
        self.symbol = symbol
        self.timeframe = timeframe
        self.data = None
        self.trades = []
        self.performance_metrics = {}
        
    def connect_mt5(self, login=None, password=None, server=None):
        """Connect to MetaTrader 5 terminal"""
        if not mt5.initialize():
            print("Failed to initialize MT5")
            return False
            
        if login and password and server:
            if not mt5.login(login, password, server):
                print("Failed to login to MT5")
                return False
                
        print("Connected to MT5 successfully")
        return True
    
    def get_historical_data(self, start_date, end_date, count=10000):
        """Get historical price data"""
        try:
            # Convert dates to datetime
            if isinstance(start_date, str):
                start_date = datetime.strptime(start_date, '%Y-%m-%d')
            if isinstance(end_date, str):
                end_date = datetime.strptime(end_date, '%Y-%m-%d')
                
            # Get rates
            rates = mt5.copy_rates_range(self.symbol, self.timeframe, start_date, end_date)
            
            if rates is None or len(rates) == 0:
                print("No data received")
                return False
                
            # Convert to DataFrame
            self.data = pd.DataFrame(rates)
            self.data['time'] = pd.to_datetime(self.data['time'], unit='s')
            self.data.set_index('time', inplace=True)
            
            print(f"Retrieved {len(self.data)} bars of data")
            return True
            
        except Exception as e:
            print(f"Error getting historical data: {e}")
            return False
    
    def calculate_technical_indicators(self):
        """Calculate technical indicators for strategy signals"""
        if self.data is None:
            print("No data available")
            return False
            
        # RSI
        self.data['rsi'] = self.calculate_rsi(self.data['close'], 14)
        
        # Moving Averages
        self.data['ma_fast'] = self.data['close'].ewm(span=10).mean()
        self.data['ma_slow'] = self.data['close'].ewm(span=20).mean()
        
        # MACD
        macd_data = self.calculate_macd(self.data['close'])
        self.data['macd'] = macd_data['macd']
        self.data['macd_signal'] = macd_data['signal']
        self.data['macd_histogram'] = macd_data['histogram']
        
        # ATR for volatility
        self.data['atr'] = self.calculate_atr(self.data, 14)
        
        # Bollinger Bands
        bb_data = self.calculate_bollinger_bands(self.data['close'], 20, 2)
        self.data['bb_upper'] = bb_data['upper']
        self.data['bb_middle'] = bb_data['middle']
        self.data['bb_lower'] = bb_data['lower']
        
        print("Technical indicators calculated")
        return True
    
    def calculate_rsi(self, prices, period=14):
        """Calculate RSI indicator"""
        delta = prices.diff()
        gain = (delta.where(delta > 0, 0)).rolling(window=period).mean()
        loss = (-delta.where(delta < 0, 0)).rolling(window=period).mean()
        rs = gain / loss
        rsi = 100 - (100 / (1 + rs))
        return rsi
    
    def calculate_macd(self, prices, fast=12, slow=26, signal=9):
        """Calculate MACD indicator"""
        ema_fast = prices.ewm(span=fast).mean()
        ema_slow = prices.ewm(span=slow).mean()
        macd = ema_fast - ema_slow
        macd_signal = macd.ewm(span=signal).mean()
        macd_histogram = macd - macd_signal
        
        return {
            'macd': macd,
            'signal': macd_signal,
            'histogram': macd_histogram
        }
    
    def calculate_atr(self, data, period=14):
        """Calculate Average True Range"""
        high_low = data['high'] - data['low']
        high_close = np.abs(data['high'] - data['close'].shift())
        low_close = np.abs(data['low'] - data['close'].shift())
        
        true_range = np.maximum(high_low, np.maximum(high_close, low_close))
        atr = true_range.rolling(window=period).mean()
        return atr
    
    def calculate_bollinger_bands(self, prices, period=20, std_dev=2):
        """Calculate Bollinger Bands"""
        middle = prices.rolling(window=period).mean()
        std = prices.rolling(window=period).std()
        upper = middle + (std * std_dev)
        lower = middle - (std * std_dev)
        
        return {
            'upper': upper,
            'middle': middle,
            'lower': lower
        }
    
    def generate_signals(self, rsi_oversold=30, rsi_overbought=70):
        """Generate buy/sell signals based on strategy rules"""
        if self.data is None:
            print("No data available")
            return False
            
        # Initialize signal columns
        self.data['signal'] = 0
        self.data['position'] = 0
        
        # Generate signals
        for i in range(1, len(self.data)):
            # Buy signal conditions
            buy_condition = (
                self.data['rsi'].iloc[i] < rsi_oversold and
                self.data['rsi'].iloc[i-1] >= rsi_oversold and
                self.data['ma_fast'].iloc[i] > self.data['ma_slow'].iloc[i] and
                self.data['ma_fast'].iloc[i-1] <= self.data['ma_slow'].iloc[i-1] and
                self.data['macd'].iloc[i] > self.data['macd_signal'].iloc[i] and
                self.data['macd'].iloc[i-1] <= self.data['macd_signal'].iloc[i-1]
            )
            
            # Sell signal conditions
            sell_condition = (
                self.data['rsi'].iloc[i] > rsi_overbought and
                self.data['rsi'].iloc[i-1] <= rsi_overbought and
                self.data['ma_fast'].iloc[i] < self.data['ma_slow'].iloc[i] and
                self.data['ma_fast'].iloc[i-1] >= self.data['ma_slow'].iloc[i-1] and
                self.data['macd'].iloc[i] < self.data['macd_signal'].iloc[i] and
                self.data['macd'].iloc[i-1] >= self.data['macd_signal'].iloc[i-1]
            )
            
            if buy_condition:
                self.data['signal'].iloc[i] = 1  # Buy signal
            elif sell_condition:
                self.data['signal'].iloc[i] = -1  # Sell signal
        
        # Generate position changes
        self.data['position'] = self.data['signal'].shift(1).fillna(0)
        
        print(f"Generated {len(self.data[self.data['signal'] != 0])} signals")
        return True
    
    def backtest_strategy(self, initial_capital=10000, lot_size=0.1, 
                         stop_loss_pips=50, take_profit_pips=100,
                         spread_pips=2, commission_per_lot=0.0):
        """Backtest the trading strategy"""
        if self.data is None:
            print("No data available for backtesting")
            return False
            
        # Initialize backtesting variables
        capital = initial_capital
        position = 0
        entry_price = 0
        stop_loss = 0
        take_profit = 0
        trades = []
        
        pip_value = 0.0001 if 'JPY' not in self.symbol else 0.01
        
        for i, (timestamp, row) in enumerate(self.data.iterrows()):
            current_price = row['close']
            
            # Check for position exit
            if position != 0:
                exit_triggered = False
                exit_reason = ""
                
                if position == 1:  # Long position
                    if current_price <= stop_loss:
                        exit_triggered = True
                        exit_reason = "Stop Loss"
                    elif current_price >= take_profit:
                        exit_triggered = True
                        exit_reason = "Take Profit"
                elif position == -1:  # Short position
                    if current_price >= stop_loss:
                        exit_triggered = True
                        exit_reason = "Stop Loss"
                    elif current_price <= take_profit:
                        exit_triggered = True
                        exit_reason = "Take Profit"
                
                if exit_triggered:
                    # Calculate P&L
                    if position == 1:
                        pnl = (current_price - entry_price) * lot_size * 100000 / pip_value
                    else:
                        pnl = (entry_price - current_price) * lot_size * 100000 / pip_value
                    
                    # Subtract spread and commission
                    pnl -= spread_pips * lot_size * 10
                    pnl -= commission_per_lot * lot_size
                    
                    capital += pnl
                    
                    # Record trade
                    trade = {
                        'entry_time': entry_time,
                        'exit_time': timestamp,
                        'entry_price': entry_price,
                        'exit_price': current_price,
                        'position': position,
                        'lot_size': lot_size,
                        'pnl': pnl,
                        'exit_reason': exit_reason,
                        'capital': capital
                    }
                    trades.append(trade)
                    
                    position = 0
                    entry_price = 0
                    stop_loss = 0
                    take_profit = 0
            
            # Check for new position entry
            if position == 0 and row['position'] != 0:
                position = row['position']
                entry_price = current_price
                entry_time = timestamp
                
                if position == 1:  # Long position
                    stop_loss = entry_price - stop_loss_pips * pip_value
                    take_profit = entry_price + take_profit_pips * pip_value
                else:  # Short position
                    stop_loss = entry_price + stop_loss_pips * pip_value
                    take_profit = entry_price - take_profit_pips * pip_value
        
        # Close any remaining position
        if position != 0:
            current_price = self.data['close'].iloc[-1]
            if position == 1:
                pnl = (current_price - entry_price) * lot_size * 100000 / pip_value
            else:
                pnl = (entry_price - current_price) * lot_size * 100000 / pip_value
            
            pnl -= spread_pips * lot_size * 10
            pnl -= commission_per_lot * lot_size
            capital += pnl
            
            trade = {
                'entry_time': entry_time,
                'exit_time': self.data.index[-1],
                'entry_price': entry_price,
                'exit_price': current_price,
                'position': position,
                'lot_size': lot_size,
                'pnl': pnl,
                'exit_reason': "End of Data",
                'capital': capital
            }
            trades.append(trade)
        
        self.trades = trades
        self.performance_metrics = self.calculate_performance_metrics(trades, initial_capital)
        
        print(f"Backtesting completed. Final capital: ${capital:.2f}")
        print(f"Total trades: {len(trades)}")
        
        return True
    
    def calculate_performance_metrics(self, trades, initial_capital):
        """Calculate comprehensive performance metrics"""
        if not trades:
            return {}
        
        df_trades = pd.DataFrame(trades)
        
        # Basic metrics
        total_trades = len(df_trades)
        winning_trades = len(df_trades[df_trades['pnl'] > 0])
        losing_trades = len(df_trades[df_trades['pnl'] < 0])
        
        win_rate = (winning_trades / total_trades * 100) if total_trades > 0 else 0
        
        total_pnl = df_trades['pnl'].sum()
        total_return = (total_pnl / initial_capital) * 100
        
        # Profit/Loss analysis
        gross_profit = df_trades[df_trades['pnl'] > 0]['pnl'].sum()
        gross_loss = abs(df_trades[df_trades['pnl'] < 0]['pnl'].sum())
        
        profit_factor = gross_profit / gross_loss if gross_loss > 0 else float('inf')
        
        # Average trade metrics
        avg_win = df_trades[df_trades['pnl'] > 0]['pnl'].mean() if winning_trades > 0 else 0
        avg_loss = df_trades[df_trades['pnl'] < 0]['pnl'].mean() if losing_trades > 0 else 0
        
        # Risk metrics
        returns = df_trades['pnl'] / initial_capital
        sharpe_ratio = returns.mean() / returns.std() * np.sqrt(252) if returns.std() > 0 else 0
        
        # Drawdown analysis
        df_trades['cumulative_pnl'] = df_trades['pnl'].cumsum()
        df_trades['running_max'] = df_trades['cumulative_pnl'].expanding().max()
        df_trades['drawdown'] = df_trades['cumulative_pnl'] - df_trades['running_max']
        max_drawdown = df_trades['drawdown'].min()
        
        # Consecutive wins/losses
        df_trades['win'] = df_trades['pnl'] > 0
        df_trades['consecutive'] = (df_trades['win'] != df_trades['win'].shift()).cumsum()
        consecutive_wins = df_trades.groupby('consecutive')['win'].sum().max()
        consecutive_losses = df_trades.groupby('consecutive')['win'].apply(lambda x: len(x) - x.sum()).max()
        
        metrics = {
            'total_trades': total_trades,
            'winning_trades': winning_trades,
            'losing_trades': losing_trades,
            'win_rate': win_rate,
            'total_pnl': total_pnl,
            'total_return': total_return,
            'gross_profit': gross_profit,
            'gross_loss': gross_loss,
            'profit_factor': profit_factor,
            'avg_win': avg_win,
            'avg_loss': avg_loss,
            'sharpe_ratio': sharpe_ratio,
            'max_drawdown': max_drawdown,
            'consecutive_wins': consecutive_wins,
            'consecutive_losses': consecutive_losses,
            'final_capital': initial_capital + total_pnl
        }
        
        return metrics
    
    def optimize_parameters(self, parameter_ranges):
        """Optimize strategy parameters for maximum profit"""
        best_metrics = None
        best_params = None
        best_return = -float('inf')
        
        print("Starting parameter optimization...")
        
        # Generate parameter combinations
        param_combinations = []
        for rsi_os in parameter_ranges['rsi_oversold']:
            for rsi_ob in parameter_ranges['rsi_overbought']:
                for sl in parameter_ranges['stop_loss']:
                    for tp in parameter_ranges['take_profit']:
                        param_combinations.append({
                            'rsi_oversold': rsi_os,
                            'rsi_overbought': rsi_ob,
                            'stop_loss': sl,
                            'take_profit': tp
                        })
        
        print(f"Testing {len(param_combinations)} parameter combinations...")
        
        for i, params in enumerate(param_combinations):
            if i % 100 == 0:
                print(f"Progress: {i}/{len(param_combinations)}")
            
            # Generate signals with current parameters
            self.generate_signals(params['rsi_oversold'], params['rsi_overbought'])
            
            # Backtest with current parameters
            self.backtest_strategy(
                stop_loss_pips=params['stop_loss'],
                take_profit_pips=params['take_profit']
            )
            
            # Check if this is the best result
            if self.performance_metrics['total_return'] > best_return:
                best_return = self.performance_metrics['total_return']
                best_metrics = self.performance_metrics.copy()
                best_params = params.copy()
        
        print(f"Optimization completed. Best return: {best_return:.2f}%")
        print(f"Best parameters: {best_params}")
        
        return best_params, best_metrics
    
    def plot_results(self, save_path=None):
        """Plot backtesting results and performance charts"""
        if not self.trades:
            print("No trades to plot")
            return
        
        df_trades = pd.DataFrame(self.trades)
        
        # Create subplots
        fig, axes = plt.subplots(2, 2, figsize=(15, 10))
        fig.suptitle('Strategy Performance Analysis', fontsize=16)
        
        # 1. Equity curve
        axes[0, 0].plot(df_trades['exit_time'], df_trades['capital'])
        axes[0, 0].set_title('Equity Curve')
        axes[0, 0].set_ylabel('Capital ($)')
        axes[0, 0].grid(True)
        
        # 2. Drawdown
        df_trades['cumulative_pnl'] = df_trades['pnl'].cumsum()
        df_trades['running_max'] = df_trades['cumulative_pnl'].expanding().max()
        df_trades['drawdown'] = df_trades['cumulative_pnl'] - df_trades['running_max']
        
        axes[0, 1].fill_between(df_trades['exit_time'], df_trades['drawdown'], 0, alpha=0.3, color='red')
        axes[0, 1].set_title('Drawdown')
        axes[0, 1].set_ylabel('Drawdown ($)')
        axes[0, 1].grid(True)
        
        # 3. P&L distribution
        axes[1, 0].hist(df_trades['pnl'], bins=20, alpha=0.7, edgecolor='black')
        axes[1, 0].set_title('P&L Distribution')
        axes[1, 0].set_xlabel('P&L ($)')
        axes[1, 0].set_ylabel('Frequency')
        axes[1, 0].grid(True)
        
        # 4. Monthly returns
        df_trades['month'] = df_trades['exit_time'].dt.to_period('M')
        monthly_returns = df_trades.groupby('month')['pnl'].sum()
        
        axes[1, 1].bar(range(len(monthly_returns)), monthly_returns.values)
        axes[1, 1].set_title('Monthly Returns')
        axes[1, 1].set_xlabel('Month')
        axes[1, 1].set_ylabel('P&L ($)')
        axes[1, 1].grid(True)
        
        plt.tight_layout()
        
        if save_path:
            plt.savefig(save_path, dpi=300, bbox_inches='tight')
            print(f"Chart saved to {save_path}")
        
        plt.show()
    
    def print_performance_report(self):
        """Print detailed performance report"""
        if not self.performance_metrics:
            print("No performance metrics available")
            return
        
        print("\n" + "="*50)
        print("STRATEGY PERFORMANCE REPORT")
        print("="*50)
        
        print(f"Total Trades: {self.performance_metrics['total_trades']}")
        print(f"Winning Trades: {self.performance_metrics['winning_trades']}")
        print(f"Losing Trades: {self.performance_metrics['losing_trades']}")
        print(f"Win Rate: {self.performance_metrics['win_rate']:.2f}%")
        print(f"Total P&L: ${self.performance_metrics['total_pnl']:.2f}")
        print(f"Total Return: {self.performance_metrics['total_return']:.2f}%")
        print(f"Final Capital: ${self.performance_metrics['final_capital']:.2f}")
        
        print("\n" + "-"*30)
        print("PROFIT/LOSS ANALYSIS")
        print("-"*30)
        print(f"Gross Profit: ${self.performance_metrics['gross_profit']:.2f}")
        print(f"Gross Loss: ${self.performance_metrics['gross_loss']:.2f}")
        print(f"Profit Factor: {self.performance_metrics['profit_factor']:.2f}")
        print(f"Average Win: ${self.performance_metrics['avg_win']:.2f}")
        print(f"Average Loss: ${self.performance_metrics['avg_loss']:.2f}")
        
        print("\n" + "-"*30)
        print("RISK METRICS")
        print("-"*30)
        print(f"Sharpe Ratio: {self.performance_metrics['sharpe_ratio']:.2f}")
        print(f"Max Drawdown: ${self.performance_metrics['max_drawdown']:.2f}")
        print(f"Consecutive Wins: {self.performance_metrics['consecutive_wins']}")
        print(f"Consecutive Losses: {self.performance_metrics['consecutive_losses']}")
        
        print("\n" + "="*50)

def main():
    """Main function to run the strategy analyzer"""
    # Initialize analyzer
    analyzer = StrategyAnalyzer(symbol="EURUSD", timeframe=mt5.TIMEFRAME_H1)
    
    # Connect to MT5 (optional - can work with offline data)
    # analyzer.connect_mt5()
    
    # Get historical data
    start_date = "2023-01-01"
    end_date = "2024-01-01"
    
    if analyzer.get_historical_data(start_date, end_date):
        # Calculate technical indicators
        analyzer.calculate_technical_indicators()
        
        # Generate trading signals
        analyzer.generate_signals()
        
        # Run backtest
        analyzer.backtest_strategy(
            initial_capital=10000,
            lot_size=0.1,
            stop_loss_pips=50,
            take_profit_pips=100
        )
        
        # Print performance report
        analyzer.print_performance_report()
        
        # Plot results
        analyzer.plot_results("strategy_performance.png")
        
        # Optional: Run parameter optimization
        print("\nRunning parameter optimization...")
        parameter_ranges = {
            'rsi_oversold': [20, 25, 30, 35],
            'rsi_overbought': [65, 70, 75, 80],
            'stop_loss': [30, 40, 50, 60],
            'take_profit': [60, 80, 100, 120]
        }
        
        best_params, best_metrics = analyzer.optimize_parameters(parameter_ranges)
        print(f"\nBest parameters found: {best_params}")
        print(f"Best return: {best_metrics['total_return']:.2f}%")
    
    # Disconnect from MT5
    mt5.shutdown()

if __name__ == "__main__":
    main()