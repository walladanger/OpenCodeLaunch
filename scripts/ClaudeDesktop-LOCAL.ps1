# ClaudeDesktop-LOCAL.ps1 - Claude Desktop routed through OpenCodex (gateway profile),
# native Claude Desktop restored when the app closes.
. (Join-Path $PSScriptRoot 'lib.ps1')

$app = 'C:\Users\Warwick\AppData\Local\Microsoft\WindowsApps\claude-desktop.exe'
Write-LauncherLog 'Claude Desktop LOCAL: start'

if (-not (Ensure-OpenCodex)) { exit 1 }
Start-OllamaIfNeeded

# Quit any existing Claude Desktop instance so the 3P gateway profile loads cleanly at startup.
$existing = Get-Process -Name 'claude' -ErrorAction SilentlyContinue
if ($existing) {
    Write-LauncherLog "stopping $($existing.Count) existing claude process(es)"
    $existing | Stop-Process -Force -ErrorAction SilentlyContinue
    $deadline = (Get-Date).AddSeconds(10)
    while ((Get-Date) -lt $deadline -and (Get-Process -Name 'claude' -ErrorAction SilentlyContinue)) {
        Start-Sleep -Milliseconds 300
    }
}

$applyOut = & $script:Ocx claude desktop apply 2>&1
$applyCode = $LASTEXITCODE
if ($applyCode -ne 0) {
    $msg = ($applyOut | Out-String).Trim()
    Write-LauncherLog "claude desktop apply FAILED (exit $applyCode): $msg"
    Add-Content -Path (Join-Path $script:LogDir 'launcher-errors.log') -Value ("$(Get-Date -Format 's')  ocx claude desktop apply failed:`r`n$msg`r`n") -Encoding utf8
    [System.Windows.Forms.MessageBox]::Show(
        "Failed to apply OpenCodex Claude Desktop profile.`n`n$msg",
        'Claude Desktop - LOCAL', 'OK', 'Warning') | Out-Null
    exit 1
}

$onOut = & $script:Ocx integration native claude-desktop on 2>&1
$onCode = $LASTEXITCODE
if ($onCode -ne 0) {
    $msg = ($onOut | Out-String).Trim()
    Write-LauncherLog "native claude-desktop on FAILED (exit $onCode): $msg"
    Add-Content -Path (Join-Path $script:LogDir 'launcher-errors.log') -Value ("$(Get-Date -Format 's')  ocx integration native claude-desktop on failed:`r`n$msg`r`n") -Encoding utf8
}
Write-LauncherLog 'claude desktop profile applied (gateway)'

try {
    Start-Process -FilePath $app -WindowStyle Normal
    # Wait up to 20s for Claude Desktop to spawn its main process
    $spawnDeadline = (Get-Date).AddSeconds(20)
    while ((Get-Date) -lt $spawnDeadline -and -not (Get-Process -Name 'claude' -ErrorAction SilentlyContinue)) {
        Start-Sleep -Milliseconds 500
    }
    if (-not (Get-Process -Name 'claude' -ErrorAction SilentlyContinue)) {
        Write-LauncherLog 'WARNING: claude process did not appear within 20s'
    } else {
        Write-LauncherLog 'claude desktop running (gateway); waiting for exit'
        while (Get-Process -Name 'claude' -ErrorAction SilentlyContinue) {
            Start-Sleep -Seconds 2
        }
    }
}
finally {
    & $script:Ocx integration native claude-desktop off | Out-Null
    Write-LauncherLog 'claude desktop restored to native'
}
