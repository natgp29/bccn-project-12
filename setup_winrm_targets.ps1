# ================================
# setup_winrm_targets.ps1 - Configure WinRM on target Windows machines
# ================================

# PowerShell script to configure WinRM on Windows target machines
# Run this on each Windows machine you want to monitor

param(
    [switch]$EnableHTTPS = $false,
    [switch]$ConfigureFirewall = $true,
    [string]$AllowedIPs = "*"  # Comma-separated list of IPs, or * for all
)

Write-Host "Windows Network Monitoring - WinRM Target Configuration" -ForegroundColor Cyan
Write-Host "=" * 60

# Check if running as Administrator
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host "ERROR: This script must be run as Administrator" -ForegroundColor Red
    exit 1
}

Write-Host "✓ Running as Administrator" -ForegroundColor Green

# Enable WinRM service
Write-Host "`nConfiguring WinRM service..." -ForegroundColor Yellow
try {
    # Quick config WinRM
    winrm quickconfig -y -quiet
    Write-Host "✓ WinRM quick configuration completed" -ForegroundColor Green
    
    # Enable basic authentication (required for Python winrm)
    winrm set winrm/config/service/auth '@{Basic="true"}'
    Write-Host "✓ Basic authentication enabled" -ForegroundColor Green
    
    # Allow unencrypted traffic (for HTTP connections)
    winrm set winrm/config/service '@{AllowUnencrypted="true"}'
    Write-Host "✓ Unencrypted connections allowed (HTTP)" -ForegroundColor Green
    
    # Increase memory limits for large operations
    winrm set winrm/config/winrs '@{MaxMemoryPerShellMB="1024"}'
    winrm set winrm/config/winrs '@{MaxProcessesPerShell="50"}'
    winrm set winrm/config/winrs '@{MaxShellsPerUser="30"}'
    Write-Host "✓ Memory and process limits configured" -ForegroundColor Green
    
} catch {
    Write-Host "ERROR: Failed to configure WinRM: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Configure HTTPS if requested
if ($EnableHTTPS) {
    Write-Host "`nConfiguring HTTPS listener..." -ForegroundColor Yellow
    try {
        # Create self-signed certificate
        $cert = New-SelfSignedCertificate -DnsName $env:COMPUTERNAME -CertStoreLocation Cert:\LocalMachine\My
        
        # Create HTTPS listener
        winrm create winrm/config/Listener?Address=*+Transport=HTTPS "@{Hostname=`"$env:COMPUTERNAME`";CertificateThumbprint=`"$($cert.Thumbprint)`"}"
        Write-Host "✓ HTTPS listener created with self-signed certificate" -ForegroundColor Green
    } catch {
        Write-Host "WARNING: Failed to configure HTTPS: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Configure Windows Firewall
if ($ConfigureFirewall) {
    Write-Host "`nConfiguring Windows Firewall..." -ForegroundColor Yellow
    try {
        # Allow WinRM HTTP
        New-NetFirewallRule -DisplayName "WinRM HTTP Monitoring" -Direction Inbound -Protocol TCP -LocalPort 5985 -Action Allow -RemoteAddress $AllowedIPs
        Write-Host "✓ Firewall rule created for WinRM HTTP (port 5985)" -ForegroundColor Green
        
        if ($EnableHTTPS) {
            # Allow WinRM HTTPS
            New-NetFirewallRule -DisplayName "WinRM HTTPS Monitoring" -Direction Inbound -Protocol TCP -LocalPort 5986 -Action Allow -RemoteAddress $AllowedIPs
            Write-Host "✓ Firewall rule created for WinRM HTTPS (port 5986)" -ForegroundColor Green
        }
    } catch {
        Write-Host "WARNING: Some firewall rules may already exist" -ForegroundColor Yellow
    }
}

# Display configuration summary
Write-Host "`nWinRM Configuration Summary:" -ForegroundColor Cyan
Write-Host "=" * 40
winrm get winrm/config/service
Write-Host "`nListeners:" -ForegroundColor Yellow
winrm enumerate winrm/config/listener

Write-Host "`nConfiguration Complete!" -ForegroundColor Green
Write-Host "This machine is now ready to be monitored remotely via WinRM" -ForegroundColor Green

if ($AllowedIPs -ne "*") {
    Write-Host "`nSecurity Note: Access is restricted to IPs: $AllowedIPs" -ForegroundColor Yellow
} else {
    Write-Host "`nSecurity Warning: WinRM is accessible from ANY IP address!" -ForegroundColor Red
    Write-Host "Consider restricting access by running:" -ForegroundColor Yellow
    Write-Host "  .\setup_winrm_targets.ps1 -AllowedIPs '192.168.1.0/24'" -ForegroundColor Yellow
}

# ================================
# config.json - Windows-only configuration
# ================================
{
    "devices": [
        {
            "name": "Windows Web Server",
            "ip": "192.168.1.100",
            "connection_type": "winrm",
            "username": "Administrator",
            "password": "YourSecurePassword123!",
            "domain": "",
            "winrm_port": 5985,
            "winrm_ssl": false,
            "services": [
                {"name": "W3SVC", "display_name": "World Wide Web Publishing Service"},
                {"name": "IISADMIN", "display_name": "IIS Admin Service"},
                {"name": "WAS", "display_name": "Windows Process Activation Service"},
                {"name": "Dnscache", "display_name": "DNS Client"}
            ],
            "processes": [
                {"name": "w3wp.exe", "path": "", "service_related": true},
                {"name": "MyWebApp.exe", "path": "C:\\inetpub\\wwwroot\\MyWebApp\\MyWebApp.exe", "args": "--port 8080"}
            ],
            "ports": [80, 443, 8080],
            "network_adapters": ["Ethernet", "Wi-Fi"],
            "custom_checks": [
                {
                    "name": "IIS Default App Pool",
                    "command": "Import-Module WebAdministration; (Get-WebAppPoolState -Name 'DefaultAppPool').Value"
                },
                {
                    "name": "Website Response Test",
                    "command": "try { $response = Invoke-WebRequest -Uri 'http://localhost' -TimeoutSec 10; $response.StatusCode } catch { 'Failed: ' + $_.Exception.Message }"
                },
                {
                    "name": "Disk Space C: Drive",
                    "command": "Get-WmiObject -Class Win32_LogicalDisk -Filter \"DeviceID='C:'\" | ForEach { [math]::Round($_.FreeSpace/1GB,2) }"
                }
            ]
        },
        {
            "name": "Windows Database Server",
            "ip": "192.168.1.101", 
            "connection_type": "winrm",
            "username": "sa",
            "password": "DatabasePassword123!",
            "domain": "COMPANY",
            "winrm_port": 5985,
            "winrm_ssl": false,
            "services": [
                {"name": "MSSQLSERVER", "display_name": "SQL Server (MSSQLSERVER)"},
                {"name": "SQLSERVERAGENT", "display_name": "SQL Server Agent (MSSQLSERVER)"},
                {"name": "MSSQLFDLauncher", "display_name": "SQL Full-text Filter Daemon Launcher"},
                {"name": "SQLBrowser", "display_name": "SQL Server Browser"}
            ],
            "processes": [
                {"name": "sqlservr.exe", "path": "", "service_related": true},
                {"name": "BackupUtility.exe", "path": "C:\\DatabaseTools\\BackupUtility.exe", "args": "--auto"}
            ],
            "ports": [1433, 1434],
            "network_adapters": ["Ethernet"],
            "custom_checks": [
                {
                    "name": "SQL Server Connection Test",
                    "command": "try { sqlcmd -S localhost -Q 'SELECT @@VERSION' -l 10 -W; 'Connection successful' } catch { 'Connection failed' }"
                },
                {
                    "name": "Database Backup Status",
                    "command": "sqlcmd -S localhost -Q \"SELECT TOP 1 database_name, backup_finish_date, type FROM msdb.dbo.backupset WHERE type = 'D' ORDER BY backup_finish_date DESC\" -h-1"
                },
                {
                    "name": "SQL Server Error Log Check",
                    "command": "sqlcmd -S localhost -Q \"EXEC xp_readerrorlog 0, 1, 'error'\" -h-1 | Select-String 'Error' | Select-Object -First 5"
                }
            ]
        },
        {
            "name": "Windows Domain Controller",
            "ip": "192.168.1.102",
            "connection_type": "winrm", 
            "username": "Administrator",
            "password": "DomainPassword123!",
            "domain": "COMPANY",
            "winrm_port": 5985,
            "winrm_ssl": false,
            "services": [
                {"name": "NTDS", "display_name": "Active Directory Domain Services"},
                {"name": "DNS", "display_name": "DNS Server"},
                {"name": "Netlogon", "display_name": "Netlogon"},
                {"name": "kdc", "display_name": "Kerberos Key Distribution Center"},
                {"name": "ADWS", "display_name": "Active Directory Web Services"}
            ],
            "processes": [
                {"name": "lsass.exe", "path": "", "service_related": true},
                {"name": "dns.exe", "path": "", "service_related": true}
            ],
            "ports": [53, 88, 135, 389, 445, 464, 636, 3268, 3269],
            "network_adapters": ["Ethernet"],
            "custom_checks": [
                {
                    "name": "Domain Controller Diagnostics",
                    "command": "dcdiag /test:dns /test:connectivity /v | Select-String 'passed|failed'"
                },
                {
                    "name": "Active Directory Replication",
                    "command": "repadmin /showrepl | Select-String 'successful|error' | Select-Object -First 10"
                },
                {
                    "name": "SYSVOL Share Access",
                    "command": "Test-Path '\\\\localhost\\SYSVOL'"
                },
                {
                    "name": "DNS Zone Health", 
                    "command": "Get-DnsServerZone | Where-Object {$_.ZoneType -eq 'Primary'} | Select-Object ZoneName, IsDsIntegrated"
                }
            ]
        }
    ],
    "monitoring": {
        "ping_timeout": 3,
        "port_timeout": 5,
        "winrm_timeout": 30,
        "retry_attempts": 2,
        "recovery_enabled": true,
        "auto_restart_services": true,
        "auto_restart_processes": true,
        "network_reset_enabled": false,
        "parallel_monitoring": true,
        "health_check_interval": 300
    },
    "logging": {
        "log_file": "monitoring.log",
        "csv_file": "monitoring_history.csv",
        "level": "INFO",
        "max_log_size_mb": 50,
        "backup_count": 5,
        "enable_debug": false
    },
    "alerts": {
        "email_enabled": false,
        "email_smtp": "smtp.company.com",
        "email_port": 587,
        "email_user": "monitoring@company.com",
        "email_password": "EmailPassword123!",
        "email_recipients": ["admin@company.com", "it-team@company.com"],
        "windows_event_log": true,
        "event_log_source": "WindowsNetworkMonitoring"
    },
    "recovery_options": {
        "max_restart_attempts": 3,
        "restart_delay_seconds": 30,
        "escalation_enabled": false,
        "escalation_email": "critical@company.com"
    }
}
