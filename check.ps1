# --- Configuration ---
$webhookUrl = "https://discordapp.com/api/webhooks/1471032634221269036/gTDGhWwR_W6aXJcheQ7QWbwGdgm45ccUKnVj0vqGVDANinE9sWddXGcc9bx6Ez05A05w" 
$reportPath = "$env:USERPROFILE\Desktop\Scan_Report.txt"
$userName = $env:USERNAME
$computerName = $env:COMPUTERNAME

# Prepare Report Header
$report = "====================================================`n"
$report += "        COMPREHENSIVE PC CHECK REPORT (PRO)        `n"
$report += "      User: $userName | MF | W | PC: $computerName           `n"
$report += "      Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm') `n"
$report += "====================================================`n`n"

# 1. Windows Defender Logs (Detection History)
$report += "[1] WINDOWS DEFENDER DETECTION LOGS:`n"
$threats = Get-MpThreatDetection | Select-Object ThreatName, Resources, TimeDetection
if ($threats) {
    foreach ($t in $threats) {
        $report += "[!] THREAT: $($t.ThreatName)`n"
        $report += "    PATH: $($t.Resources)`n"
        $report += "    TIME: $($t.TimeDetection)`n"
        $report += "----------------------------------------------------`n"
    }
} else { $report += "[-] No threats detected in system logs.`n" }

# 2. Hardware & External Devices (DMA / USB / HID)
$report += "`n[2] HARDWARE & EXTERNAL DEVICES (USB/DMA):`n"
$devices = Get-PnpDevice | Where-Object { $_.InstanceId -match "USB" -or $_.Class -match "Memory" -or $_.FriendlyName -match "FTDI" }
foreach ($dev in $devices) {
    if ($dev.FriendlyName -match "FTDI" -or $dev.FriendlyName -match "DMA" -or $dev.FriendlyName -match "FPGA") {
        $report += "[!!!] WARNING: Potential DMA Device: $($dev.FriendlyName)`n"
    } elseif ($dev.Status -eq "OK") {
        $report += "[-] Device: $($dev.FriendlyName)`n"
    }
}

# 3. FiveM Mods Folder Check
$report += "`n[3] FIVEM MODS FOLDER CONTENT:`n"
$fivemPath = "$env:LOCALAPPDATA\FiveM\FiveM.app\mods"
if (Test-Path $fivemPath) {
    $mods = Get-ChildItem -Path $fivemPath
    if ($mods) {
        foreach ($mod in $mods) { $report += "[-] MOD FOUND: $($mod.Name)`n" }
    } else { $report += "[-] Mods folder is empty.`n" }
} else { $report += "[!] FiveM Mods path not found.`n" }

# 4. Active Processes (Running Hacks)
$report += "`n[4] ACTIVE SUSPICIOUS PROCESSES:`n"
$badProcs = @("Eulen", "Skript", "Lumia", "Desync", "Executor", "CheatEngine", "ProcessHacker")
foreach ($p in $badProcs) {
    if (Get-Process $p -ErrorAction SilentlyContinue) {
        $report += "[!!!] ACTIVE HACK DETECTED: $p`n"
    }
}

$report += "`n================= END OF REPORT ==================="

# Save locally
$report | Out-File -FilePath $reportPath -Encoding utf8

# Send to Discord
if ($webhookUrl -match "http") {
    $payload = @{
        content = "🚨 **New PC Check Report for User: $userName**"
        embeds = @(@{
            title = "Scan Results Summary"
            description = "Attached is the full scan report file."
            color = 16711680
        })
    }
    Invoke-RestMethod -Uri $webhookUrl -Method Post -Body ($payload | ConvertTo-Json) -ContentType "application/json"
    curl.exe -F "file=@$reportPath" $webhookUrl
}

# Cleanup and Exit
Write-Host "Scan completed successfully. Closing..." -ForegroundColor Green
Start-Sleep -Seconds 3
Stop-Process -Id $PID