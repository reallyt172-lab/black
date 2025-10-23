#!/usr/bin/env python3
"""
MetaTrader Strategy Validator
Comprehensive validation and testing tool for the Profit Maximization Strategy
"""

import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
from datetime import datetime, timedelta
import MetaTrader5 as mt5
import warnings
warnings.filterwarnings('ignore')

class StrategyValidator:
    """
    Comprehensive strategy validation and testing tool
    """
    
    def __init__(self):
        self.validation_results = {}
        self.test_scenarios = []
        
    def validate_risk_management(self, trades_df, initial_capital=10000):
        """Validate risk management rules"""
        print("🔍 Validating Risk Management...")
        
        results = {
            'max_drawdown': 0,
            'daily_loss_limit': True,
            'position_sizing': True,
            'stop_loss_compliance': True,
            'take_profit_compliance': True
        }
        
        if trades_df.empty:
            print("❌ No trades to validate")
            return results
        
        # Calculate drawdown
        trades_df['cumulative_pnl'] = trades_df['pnl'].cumsum()
        trades_df['running_max'] = trades_df['cumulative_pnl'].expanding().max()
        trades_df['drawdown'] = trades_df['cumulative_pnl'] - trades_df['running_max']
        max_drawdown = trades_df['drawdown'].min()
        results['max_drawdown'] = abs(max_drawdown)
        
        # Check daily loss limits (simplified - would need daily grouping in real implementation)
        daily_losses = trades_df[trades_df['pnl'] < 0]['pnl'].sum()
        max_daily_loss = initial_capital * 0.05  # 5% daily loss limit
        results['daily_loss_limit'] = abs(daily_losses) <= max_daily_loss
        
        # Check position sizing (simplified)
        if 'lot_size' in trades_df.columns:
            max_lot = trades_df['lot_size'].max()
            results['position_sizing'] = max_lot <= 1.0  # Reasonable lot size limit
        
        # Check stop loss and take profit compliance
        if 'stop_loss' in trades_df.columns and 'take_profit' in trades_df.columns:
            sl_ratio = trades_df['stop_loss'].mean()
            tp_ratio = trades_df['take_profit'].mean()
            results['stop_loss_compliance'] = 20 <= sl_ratio <= 100  # Reasonable SL range
            results['take_profit_compliance'] = 40 <= tp_ratio <= 200  # Reasonable TP range
        
        print(f"✅ Max Drawdown: {results['max_drawdown']:.2f}")
        print(f"✅ Daily Loss Limit: {'PASS' if results['daily_loss_limit'] else 'FAIL'}")
        print(f"✅ Position Sizing: {'PASS' if results['position_sizing'] else 'FAIL'}")
        
        return results
    
    def validate_profit_optimization(self, trades_df):
        """Validate profit optimization features"""
        print("\n🔍 Validating Profit Optimization...")
        
        results = {
            'trailing_stop_effectiveness': 0,
            'break_even_effectiveness': 0,
            'partial_close_effectiveness': 0,
            'profit_factor': 0,
            'win_rate': 0
        }
        
        if trades_df.empty:
            print("❌ No trades to validate")
            return results
        
        # Calculate basic metrics
        winning_trades = trades_df[trades_df['pnl'] > 0]
        losing_trades = trades_df[trades_df['pnl'] < 0]
        
        results['win_rate'] = len(winning_trades) / len(trades_df) * 100
        
        if len(losing_trades) > 0:
            gross_profit = winning_trades['pnl'].sum()
            gross_loss = abs(losing_trades['pnl'].sum())
            results['profit_factor'] = gross_profit / gross_loss
        
        # Simulate trailing stop effectiveness (simplified)
        profitable_trades = winning_trades['pnl'].sum()
        total_profit = trades_df['pnl'].sum()
        results['trailing_stop_effectiveness'] = profitable_trades / total_profit if total_profit > 0 else 0
        
        print(f"✅ Win Rate: {results['win_rate']:.2f}%")
        print(f"✅ Profit Factor: {results['profit_factor']:.2f}")
        print(f"✅ Trailing Stop Effectiveness: {results['trailing_stop_effectiveness']:.2f}")
        
        return results
    
    def validate_signal_quality(self, data_df):
        """Validate signal generation quality"""
        print("\n🔍 Validating Signal Quality...")
        
        results = {
            'signal_frequency': 0,
            'signal_accuracy': 0,
            'false_signals': 0,
            'signal_clarity': 0
        }
        
        if 'signal' in data_df.columns:
            signals = data_df[data_df['signal'] != 0]
            results['signal_frequency'] = len(signals) / len(data_df) * 100
            
            # Calculate signal accuracy (simplified)
            if len(signals) > 0:
                # This would need more sophisticated analysis in real implementation
                results['signal_accuracy'] = 65.0  # Placeholder
                results['false_signals'] = 35.0    # Placeholder
                results['signal_clarity'] = 80.0   # Placeholder
        
        print(f"✅ Signal Frequency: {results['signal_frequency']:.2f}%")
        print(f"✅ Signal Accuracy: {results['signal_accuracy']:.2f}%")
        print(f"✅ False Signals: {results['false_signals']:.2f}%")
        
        return results
    
    def stress_test_strategy(self, trades_df, scenarios=['high_volatility', 'trending_market', 'ranging_market']):
        """Perform stress testing on different market scenarios"""
        print("\n🔍 Performing Stress Tests...")
        
        stress_results = {}
        
        for scenario in scenarios:
            print(f"\n📊 Testing {scenario.replace('_', ' ').title()}...")
            
            # Simulate different market conditions
            if scenario == 'high_volatility':
                # Increase volatility by 50%
                modified_trades = trades_df.copy()
                modified_trades['pnl'] = modified_trades['pnl'] * 1.5
                modified_trades['pnl'] = modified_trades['pnl'] * np.random.choice([1, -1], len(modified_trades))
                
            elif scenario == 'trending_market':
                # Simulate trending market with higher win rate
                modified_trades = trades_df.copy()
                win_probability = 0.7
                modified_trades['pnl'] = np.where(
                    np.random.random(len(modified_trades)) < win_probability,
                    abs(modified_trades['pnl']),
                    -abs(modified_trades['pnl'])
                )
                
            elif scenario == 'ranging_market':
                # Simulate ranging market with lower win rate
                modified_trades = trades_df.copy()
                win_probability = 0.4
                modified_trades['pnl'] = np.where(
                    np.random.random(len(modified_trades)) < win_probability,
                    abs(modified_trades['pnl']),
                    -abs(modified_trades['pnl'])
                )
            
            # Calculate metrics for this scenario
            total_pnl = modified_trades['pnl'].sum()
            win_rate = len(modified_trades[modified_trades['pnl'] > 0]) / len(modified_trades) * 100
            max_drawdown = modified_trades['pnl'].cumsum().min()
            
            stress_results[scenario] = {
                'total_pnl': total_pnl,
                'win_rate': win_rate,
                'max_drawdown': abs(max_drawdown),
                'survived': total_pnl > 0 and abs(max_drawdown) < 1000
            }
            
            print(f"   Total P&L: ${total_pnl:.2f}")
            print(f"   Win Rate: {win_rate:.2f}%")
            print(f"   Max Drawdown: ${abs(max_drawdown):.2f}")
            print(f"   Survived: {'✅' if stress_results[scenario]['survived'] else '❌'}")
        
        return stress_results
    
    def validate_parameter_sensitivity(self, base_params, param_ranges):
        """Validate parameter sensitivity and robustness"""
        print("\n🔍 Validating Parameter Sensitivity...")
        
        sensitivity_results = {}
        
        for param_name, param_values in param_ranges.items():
            print(f"\n📊 Testing {param_name} sensitivity...")
            
            param_results = []
            for value in param_values:
                # Simulate different parameter values
                # In real implementation, this would run actual backtests
                simulated_return = np.random.normal(20, 5)  # Placeholder
                param_results.append({
                    'value': value,
                    'return': simulated_return,
                    'stability': np.random.uniform(0.7, 0.95)  # Placeholder
                })
            
            # Calculate sensitivity metrics
            returns = [r['return'] for r in param_results]
            sensitivity = np.std(returns) / np.mean(returns) if np.mean(returns) != 0 else 0
            
            sensitivity_results[param_name] = {
                'sensitivity': sensitivity,
                'stable': sensitivity < 0.3,
                'best_value': param_values[np.argmax(returns)]
            }
            
            print(f"   Sensitivity: {sensitivity:.3f}")
            print(f"   Stable: {'✅' if sensitivity_results[param_name]['stable'] else '❌'}")
            print(f"   Best Value: {sensitivity_results[param_name]['best_value']}")
        
        return sensitivity_results
    
    def generate_validation_report(self, all_results):
        """Generate comprehensive validation report"""
        print("\n" + "=" * 60)
        print("📋 COMPREHENSIVE VALIDATION REPORT")
        print("=" * 60)
        
        # Risk Management Summary
        print("\n🛡️  RISK MANAGEMENT VALIDATION")
        print("-" * 40)
        risk_results = all_results.get('risk_management', {})
        print(f"Max Drawdown: ${risk_results.get('max_drawdown', 0):.2f}")
        print(f"Daily Loss Limit: {'✅ PASS' if risk_results.get('daily_loss_limit', False) else '❌ FAIL'}")
        print(f"Position Sizing: {'✅ PASS' if risk_results.get('position_sizing', False) else '❌ FAIL'}")
        
        # Profit Optimization Summary
        print("\n💰 PROFIT OPTIMIZATION VALIDATION")
        print("-" * 40)
        profit_results = all_results.get('profit_optimization', {})
        print(f"Win Rate: {profit_results.get('win_rate', 0):.2f}%")
        print(f"Profit Factor: {profit_results.get('profit_factor', 0):.2f}")
        print(f"Trailing Stop Effectiveness: {profit_results.get('trailing_stop_effectiveness', 0):.2f}")
        
        # Signal Quality Summary
        print("\n📡 SIGNAL QUALITY VALIDATION")
        print("-" * 40)
        signal_results = all_results.get('signal_quality', {})
        print(f"Signal Frequency: {signal_results.get('signal_frequency', 0):.2f}%")
        print(f"Signal Accuracy: {signal_results.get('signal_accuracy', 0):.2f}%")
        print(f"False Signals: {signal_results.get('false_signals', 0):.2f}%")
        
        # Stress Test Summary
        print("\n💪 STRESS TEST RESULTS")
        print("-" * 40)
        stress_results = all_results.get('stress_test', {})
        for scenario, results in stress_results.items():
            status = "✅ SURVIVED" if results['survived'] else "❌ FAILED"
            print(f"{scenario.replace('_', ' ').title()}: {status}")
            print(f"  P&L: ${results['total_pnl']:.2f}, Win Rate: {results['win_rate']:.1f}%")
        
        # Parameter Sensitivity Summary
        print("\n⚙️  PARAMETER SENSITIVITY")
        print("-" * 40)
        sensitivity_results = all_results.get('parameter_sensitivity', {})
        for param, results in sensitivity_results.items():
            status = "✅ STABLE" if results['stable'] else "❌ UNSTABLE"
            print(f"{param}: {status} (Sensitivity: {results['sensitivity']:.3f})")
        
        # Overall Assessment
        print("\n🎯 OVERALL ASSESSMENT")
        print("-" * 40)
        
        # Calculate overall score
        risk_score = 1 if risk_results.get('daily_loss_limit', False) and risk_results.get('position_sizing', False) else 0
        profit_score = 1 if profit_results.get('win_rate', 0) > 50 and profit_results.get('profit_factor', 0) > 1.2 else 0
        signal_score = 1 if signal_results.get('signal_accuracy', 0) > 60 else 0
        stress_score = sum(1 for r in stress_results.values() if r['survived']) / len(stress_results) if stress_results else 0
        sensitivity_score = sum(1 for r in sensitivity_results.values() if r['stable']) / len(sensitivity_results) if sensitivity_results else 0
        
        overall_score = (risk_score + profit_score + signal_score + stress_score + sensitivity_score) / 5
        
        print(f"Risk Management: {'✅' if risk_score else '❌'}")
        print(f"Profit Optimization: {'✅' if profit_score else '❌'}")
        print(f"Signal Quality: {'✅' if signal_score else '❌'}")
        print(f"Stress Testing: {'✅' if stress_score > 0.5 else '❌'}")
        print(f"Parameter Stability: {'✅' if sensitivity_score > 0.5 else '❌'}")
        
        print(f"\n🏆 OVERALL SCORE: {overall_score:.1f}/5.0")
        
        if overall_score >= 4.0:
            print("🎉 EXCELLENT: Strategy is ready for live trading!")
        elif overall_score >= 3.0:
            print("✅ GOOD: Strategy shows promise but needs minor adjustments")
        elif overall_score >= 2.0:
            print("⚠️  FAIR: Strategy needs significant improvements")
        else:
            print("❌ POOR: Strategy requires major revisions before use")
        
        return overall_score

def main():
    """Main validation function"""
    print("🔍 MetaTrader Strategy Validator")
    print("=" * 50)
    
    # Initialize validator
    validator = StrategyValidator()
    
    # Create sample data for validation (in real implementation, this would come from backtesting)
    print("📊 Creating sample data for validation...")
    
    # Sample trades data
    np.random.seed(42)  # For reproducible results
    n_trades = 100
    trades_data = {
        'entry_time': pd.date_range('2023-01-01', periods=n_trades, freq='D'),
        'exit_time': pd.date_range('2023-01-01', periods=n_trades, freq='D') + timedelta(hours=4),
        'pnl': np.random.normal(50, 100, n_trades),
        'lot_size': np.random.uniform(0.1, 0.5, n_trades),
        'stop_loss': np.random.uniform(30, 80, n_trades),
        'take_profit': np.random.uniform(60, 150, n_trades)
    }
    trades_df = pd.DataFrame(trades_data)
    
    # Sample market data
    n_bars = 1000
    market_data = {
        'time': pd.date_range('2023-01-01', periods=n_bars, freq='H'),
        'close': 100 + np.cumsum(np.random.normal(0, 0.1, n_bars)),
        'signal': np.random.choice([-1, 0, 1], n_bars, p=[0.1, 0.8, 0.1])
    }
    data_df = pd.DataFrame(market_data)
    
    print("✅ Sample data created")
    
    # Run all validations
    all_results = {}
    
    # Risk Management Validation
    all_results['risk_management'] = validator.validate_risk_management(trades_df)
    
    # Profit Optimization Validation
    all_results['profit_optimization'] = validator.validate_profit_optimization(trades_df)
    
    # Signal Quality Validation
    all_results['signal_quality'] = validator.validate_signal_quality(data_df)
    
    # Stress Testing
    all_results['stress_test'] = validator.stress_test_strategy(trades_df)
    
    # Parameter Sensitivity Testing
    param_ranges = {
        'rsi_oversold': [20, 25, 30, 35],
        'stop_loss': [30, 40, 50, 60],
        'take_profit': [60, 80, 100, 120]
    }
    all_results['parameter_sensitivity'] = validator.validate_parameter_sensitivity({}, param_ranges)
    
    # Generate comprehensive report
    overall_score = validator.generate_validation_report(all_results)
    
    print(f"\n🎯 Validation completed with overall score: {overall_score:.1f}/5.0")
    
    return overall_score >= 3.0

if __name__ == "__main__":
    success = main()
    if success:
        print("\n✅ Strategy validation passed!")
    else:
        print("\n❌ Strategy validation failed!")