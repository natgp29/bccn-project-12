# ================================
# install_windows_dependencies.py
# ================================
#!/usr/bin/env python3
"""
Install Windows-specific dependencies for the monitoring system
"""
import subprocess
import sys
import os

def install_package(package):
    """Install a package using pip"""
    try:
        subprocess.check_call([sys.executable, "-m", "pip", "install", package])
        print(f"✓ {package} installed successfully")
        return True
    except subprocess.CalledProcessError as e:
        print(f"✗ Failed to install {package}: {e}")
        return False

def check_python_version():
    """Check if Python version is compatible"""
    if sys.version_info < (3, 6):
        print("ERROR: Python 3.6 or higher is required")
        return False
    print(f"✓ Python {sys.version.split()[0]} detected")
    return True

def check_windows():
    """Verify we're running on Windows"""
    if os.name != 'nt':
        print("ERROR: This script is designed for Windows systems only")
        return False
    print("✓ Windows system detected")
    return True

def main():
    print("Windows Network Monitoring System - Dependency Installer")
    print("=" * 60)
    
    if not check_python_version() or not check_windows():
        sys.exit(1)
    
    # Windows-specific packages
    packages = [
        "paramiko>=2.11.0",  # SSH client
        "pywinrm>=0.4.3",    # WinRM client for remote Windows management
        "psutil>=5.9.0",     # System and process utilities
        "pywin32>=227"       # Windows API bindings (for Event Log)
    ]
    
    print("\nInstalling Windows-specific packages...")
    failed_packages = []
    
    for package in packages:
        if not install_package(package):
            failed_packages.append(package)
    
    if failed_packages:
        print(f"\n✗ Failed to install: {', '.join(failed_packages)}")
        print("\nTroubleshooting:")
        print("- For pywin32 issues: pip install --upgrade setuptools wheel")
        print("- For pywinrm issues: may need Visual C++ Build Tools")
        print("- Try running as Administrator")
        sys.exit(1)
    else:
        print("\n✓ All Windows dependencies installed successfully!")
        print("\nNext steps:")
        print("1. Enable WinRM on target Windows machines:")
        print("   winrm quickconfig -y")
        print("   winrm set winrm/config/service/auth @{Basic=\"true\"}")
        print("2. Edit config.json with your Windows device details")
        print("3. Run: python monitor.py (single check)")
        print("4. Run: python monitor.py --continuous 300 (continuous monitoring)")
        print("5. Setup Task Scheduler: powershell -ExecutionPolicy Bypass .\\setup_task_scheduler.ps1")

if __name__ == "__main__":
    main()