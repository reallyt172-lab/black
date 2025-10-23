#!/usr/bin/env python3
"""
MetaTrader Strategy Installation Script
Automated setup for the Profit Maximization Strategy
"""

import os
import sys
import subprocess
import shutil
from pathlib import Path

def install_python_packages():
    """Install required Python packages"""
    print("Installing Python packages...")
    try:
        subprocess.check_call([sys.executable, "-m", "pip", "install", "-r", "requirements.txt"])
        print("✅ Python packages installed successfully")
        return True
    except subprocess.CalledProcessError as e:
        print(f"❌ Error installing Python packages: {e}")
        return False

def create_mt5_directories():
    """Create necessary MT5 directories if they don't exist"""
    print("Setting up MetaTrader 5 directories...")
    
    # Common MT5 data paths
    mt5_paths = [
        os.path.expanduser("~/AppData/Roaming/MetaQuotes/Terminal/Common/Files/MQL5/Experts"),
        os.path.expanduser("~/AppData/Roaming/MetaQuotes/Terminal/Common/Files/MQL5/Include"),
        os.path.expanduser("~/Documents/MQL5/Experts"),
        os.path.expanduser("~/Documents/MQL5/Include"),
    ]
    
    created_dirs = []
    for path in mt5_paths:
        if os.path.exists(os.path.dirname(path)):
            os.makedirs(path, exist_ok=True)
            created_dirs.append(path)
            print(f"✅ Created directory: {path}")
    
    if not created_dirs:
        print("⚠️  Could not find MT5 directories. Please manually copy files to your MT5 MQL5 folder.")
        print("   Typical locations:")
        print("   - Windows: C:\\Users\\[Username]\\AppData\\Roaming\\MetaQuotes\\Terminal\\[TerminalID]\\MQL5\\")
        print("   - Or: C:\\Users\\[Username]\\Documents\\MQL5\\")
    
    return created_dirs

def copy_strategy_files(mt5_dirs):
    """Copy strategy files to MT5 directories"""
    print("Copying strategy files...")
    
    files_to_copy = {
        "ProfitMaximizer_EA.mq5": "Experts",
        "RiskManager.mq5": "Include", 
        "ProfitOptimizer.mq5": "Include"
    }
    
    copied_files = []
    for filename, subdir in files_to_copy.items():
        if os.path.exists(filename):
            for mt5_dir in mt5_dirs:
                target_dir = os.path.join(mt5_dir, subdir)
                if os.path.exists(target_dir):
                    try:
                        shutil.copy2(filename, target_dir)
                        print(f"✅ Copied {filename} to {target_dir}")
                        copied_files.append(filename)
                        break
                    except Exception as e:
                        print(f"❌ Error copying {filename}: {e}")
        else:
            print(f"⚠️  File not found: {filename}")
    
    return copied_files

def create_demo_script():
    """Create a demo script to test the strategy"""
    demo_script = """#!/usr/bin/env python3
'''
MetaTrader Strategy Demo Script
Quick test of the Profit Maximization Strategy
'''

from strategy_analyzer import StrategyAnalyzer
import MetaTrader5 as mt5

def main():
    print("🚀 Starting MetaTrader Strategy Demo")
    print("=" * 50)
    
    # Initialize analyzer
    analyzer = StrategyAnalyzer(symbol="EURUSD", timeframe=mt5.TIMEFRAME_H1)
    
    # Try to connect to MT5 (optional)
    print("Attempting to connect to MetaTrader 5...")
    if analyzer.connect_mt5():
        print("✅ Connected to MT5")
    else:
        print("⚠️  Could not connect to MT5. Running in offline mode.")
    
    # Get sample data (last 1000 bars)
    print("\\nGetting historical data...")
    if analyzer.get_historical_data("2023-01-01", "2024-01-01"):
        print("✅ Historical data retrieved")
        
        # Calculate indicators
        print("\\nCalculating technical indicators...")
        analyzer.calculate_technical_indicators()
        print("✅ Technical indicators calculated")
        
        # Generate signals
        print("\\nGenerating trading signals...")
        analyzer.generate_signals()
        print("✅ Trading signals generated")
        
        # Run backtest
        print("\\nRunning backtest...")
        analyzer.backtest_strategy(
            initial_capital=10000,
            lot_size=0.1,
            stop_loss_pips=50,
            take_profit_pips=100
        )
        print("✅ Backtest completed")
        
        # Print results
        print("\\n" + "=" * 50)
        print("STRATEGY PERFORMANCE RESULTS")
        print("=" * 50)
        analyzer.print_performance_report()
        
        # Generate chart
        print("\\nGenerating performance chart...")
        analyzer.plot_results("demo_performance.png")
        print("✅ Chart saved as 'demo_performance.png'")
        
    else:
        print("❌ Failed to get historical data")
    
    # Disconnect from MT5
    mt5.shutdown()
    print("\\n🎉 Demo completed successfully!")
    print("\\nNext steps:")
    print("1. Review the performance results above")
    print("2. Check the generated chart: demo_performance.png")
    print("3. Copy the .mq5 files to your MT5 MQL5 folder")
    print("4. Compile and test the Expert Advisor in MetaTrader 5")

if __name__ == "__main__":
    main()
"""
    
    with open("demo_strategy.py", "w") as f:
        f.write(demo_script)
    
    print("✅ Created demo script: demo_strategy.py")

def print_installation_summary(copied_files, mt5_dirs):
    """Print installation summary and next steps"""
    print("\n" + "=" * 60)
    print("🎉 INSTALLATION COMPLETED SUCCESSFULLY!")
    print("=" * 60)
    
    print("\n📁 Files copied to MT5:")
    for file in copied_files:
        print(f"   ✅ {file}")
    
    print(f"\n📂 MT5 directories found:")
    for dir in mt5_dirs:
        print(f"   📁 {dir}")
    
    print("\n🚀 Next Steps:")
    print("1. Open MetaTrader 5")
    print("2. Open MetaEditor (F4)")
    print("3. Open and compile ProfitMaximizer_EA.mq5")
    print("4. Attach the EA to a chart")
    print("5. Configure parameters in EA settings")
    print("6. Enable AutoTrading")
    print("7. Run demo_strategy.py to test the strategy")
    
    print("\n⚠️  Important Notes:")
    print("- Always test on demo accounts first")
    print("- Start with small position sizes")
    print("- Monitor performance regularly")
    print("- Adjust parameters based on market conditions")
    
    print("\n📚 Documentation:")
    print("- Read README.md for detailed instructions")
    print("- Check strategy_config.ini for parameter explanations")
    print("- Use strategy_analyzer.py for backtesting and optimization")

def main():
    """Main installation function"""
    print("🚀 MetaTrader Profit Maximization Strategy Installer")
    print("=" * 60)
    
    # Check if we're in the right directory
    required_files = ["ProfitMaximizer_EA.mq5", "strategy_analyzer.py", "requirements.txt"]
    missing_files = [f for f in required_files if not os.path.exists(f)]
    
    if missing_files:
        print(f"❌ Missing required files: {missing_files}")
        print("Please run this script from the strategy directory")
        return False
    
    # Install Python packages
    if not install_python_packages():
        print("❌ Failed to install Python packages")
        return False
    
    # Create MT5 directories
    mt5_dirs = create_mt5_directories()
    
    # Copy strategy files
    copied_files = copy_strategy_files(mt5_dirs)
    
    # Create demo script
    create_demo_script()
    
    # Print summary
    print_installation_summary(copied_files, mt5_dirs)
    
    return True

if __name__ == "__main__":
    success = main()
    if success:
        print("\n✅ Installation completed successfully!")
        sys.exit(0)
    else:
        print("\n❌ Installation failed!")
        sys.exit(1)