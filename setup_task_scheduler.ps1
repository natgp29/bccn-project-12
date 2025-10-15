# ================================
# setup_task_scheduler.ps1 - Enhanced Windows Task Scheduler Setup
# ================================

# PowerShell script to setup Task Scheduler for Windows Monitoring System

param(
    [string]$TaskName = "WindowsNetworkMonitoring",
    [string]$ScriptPath = "C:\Monitoring\monitor.py",
    [string]$WorkingDirectory = "C:\Monitoring", 
    [int]$IntervalMinutes = 5,
    [string]$Username = "SYSTEM"
)

Write-Host "Windows Network Monitoring - Task Scheduler Setup" -ForegroundColor Cyan
Write-Host "=" * 60

# Check if script exists
if (!(Test-Path $ScriptPath)) {
    Write-Host "ERROR: Script not found at $ScriptPath" -ForegroundColor Red
    Write-Host "Please ensure monitor.py is in the correct location" -ForegroundColor Yellow
    exit 1
}

# Check if Python is available
try {
    $pythonPath = (Get-Command python).Source
    Write-Host "✓ Python found at: $pythonPath" -ForegroundColor Green
} catch {
    Write-Host "ERROR: Python not found in PATH" -ForegroundColor Red
    exit 1
}

# Remove existing task if it exists
$existingTask = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
if ($existingTask) {
    Write-Host "Removing existing task..." -ForegroundColor Yellow
    Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
}

# Create the action
$ActionParams = @{
    Execute = "python"
    Argument = "`"$ScriptPath`" --continuous 300"
    WorkingDirectory = $WorkingDirectory
}
$Action = New-ScheduledTaskAction @ActionParams

# Create trigger - runs at startup and repeats every X minutes
$TriggerParams = @{
    AtStartup = $true
}
$Trigger = New-ScheduledTaskTrigger @TriggerParams

# Set repetition
$Trigger.Repetition = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes $IntervalMinutes) | Select-Object -ExpandProperty Repetition

# Create principal (run as SYSTEM with highest privileges)
$PrincipalParams = @{
    UserId = $Username
    LogonType = if ($Username -eq "SYSTEM") { "ServiceAccount" } else { "Interactive" }
    RunLevel = "Highest"
}
$Principal = New-ScheduledTaskPrincipal @PrincipalParams

# Create settings
$SettingsParams = @{
    AllowStartIfOnBatteries = $true
    DontStopIfGoingOnBatteries = $true
    StartWhenAvailable = $true
    RestartCount = 3
    RestartInterval = (New-TimeSpan -Minutes 5)
    ExecutionTimeLimit = (New-TimeSpan -Hours 0)  # No time limit
    MultipleInstances = "IgnoreNew"
}
$Settings = New-ScheduledTaskSettingsSet @SettingsParams

# Create task description
$Description = @"
Windows Network Monitoring and Auto-Recovery System
- Monitors Windows devices, services, processes, and ports
- Automatically attempts recovery when failures are detected
- Runs continuously every $IntervalMinutes minutes
- Logs all activities to monitoring.log and monitoring_history.csv
"@

# Register the scheduled task
try {
    Register-ScheduledTask -TaskName $TaskName -Action $Action -Trigger $Trigger -Principal $Principal -Settings $Settings -Description $Description -ErrorAction Stop
    Write-Host "✓ Task '$TaskName' created successfully!" -ForegroundColor Green
} catch {
    Write-Host "ERROR: Failed to create scheduled task: $($_.Exception.Message)" -ForegroundColor Red
    exit 1
}

# Display task information
Write-Host "`nTask Configuration:" -ForegroundColor Yellow
Write-Host "  Name: $TaskName"
Write-Host "  Script: $ScriptPath"
Write-Host "  Working Directory: $WorkingDirectory"
Write-Host "  Interval: Every $IntervalMinutes minutes"
Write-Host "  Run As: $Username"
Write-Host "  Auto-restart on failure: Yes (3 attempts)"

Write-Host "`nTask Management Commands:" -ForegroundColor Cyan
Write-Host "  Start task: Start-ScheduledTask -TaskName '$TaskName'"
Write-Host "  Stop task:  Stop-ScheduledTask -TaskName '$TaskName'"
Write-Host "  View status: Get-ScheduledTask -TaskName '$TaskName' | Select-Object State"
Write-Host "  View logs: Get-Content '$WorkingDirectory\monitoring.log' -Tail 20"

# Ask to start the task immediately
$startNow = Read-Host "`nStart monitoring task now? (Y/N)"
if ($startNow -match '^[Yy]') {
    try {
        Start-ScheduledTask -TaskName $TaskName
        Write-Host "✓ Task started successfully!" -ForegroundColor Green
        Write-Host "Monitor the logs at: $WorkingDirectory\monitoring.log" -ForegroundColor Yellow
    } catch {
        Write-Host "ERROR: Failed to start task: $($_.Exception.Message)" -ForegroundColor Red
    }
}

Write-Host "`nSetup complete! The Windows monitoring system is now configured." -ForegroundColor Green

