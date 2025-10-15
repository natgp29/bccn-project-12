# Setup NATGP for Python monitoring demo

# 1️⃣ Enable WinRM
Write-Output "Enabling WinRM..."
winrm quickconfig -force

# 2️⃣ Allow unencrypted connections
Write-Output "Allowing unencrypted traffic..."
winrm set winrm/config/service '@{AllowUnencrypted="true"}'

# 3️⃣ Enable Basic authentication
Write-Output "Enabling Basic authentication..."
winrm set winrm/config/service/auth '@{Basic="true"}'

# 4️⃣ Add this machine to TrustedHosts (for demo, using localhost IP)
$localIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like "192.168.*" }).IPAddress
Write-Output "Adding $localIP to TrustedHosts..."
Set-Item WSMan:\localhost\Client\TrustedHosts -Value "$localIP" -Force

# 5️⃣ Restart WinRM service
Write-Output "Restarting WinRM service..."
Restart-Service WinRM

# 6️⃣ Confirm WinRM listeners
Write-Output "WinRM listeners configured:"
winrm enumerate winrm/config/listener

Write-Output "Setup complete. You should now be able to run Enter-PSSession from your monitor machine."
