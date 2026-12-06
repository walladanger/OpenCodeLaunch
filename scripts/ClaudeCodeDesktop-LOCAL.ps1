# ClaudeCodeDesktop-LOCAL.ps1 - Claude Code in the desktop app, routed through OpenCodex.
# Defaults to ollama/qwen3.8:27b; LM Studio and DeepSeek routes are in the picker too.
# The previous desktop profile is re-imported and native routing restored when the app closes.
. (Join-Path $PSScriptRoot 'lib.ps1')

$root    = Split-Path $PSScriptRoot -Parent
$profile = Join-Path $root 'profiles\ClaudeCodeDesktop-LOCAL.json'
$claude  = 'C:\Users\Warwick\.local\bin\claude.exe'
$app     = 'C:\Users\Warwick\AppData\Local\Microsoft\WindowsApps\claude-desktop.exe'
Write-LauncherLog 'Claude Code Desktop LOCAL: start'

if (-not (Ensure-OpenCodex)) { exit 1 }
Start-OllamaIfNeeded
Start-LMStudioIfNeeded

# The desktop app reads its profile at startup, so a running instance must be restarted.
$running = Get-Process -Name 'claude' -ErrorAction SilentlyContinue
if ($running) {
    $answer = [System.Windows.Forms.MessageBox]::Show(
        "Claude Desktop is already running.`n`nRestart it now so Claude Code can run on your local models?",
        'Claude Code Desktop - LOCAL', 'OKCancel', 'Question')
    if ($answer -ne 'OK') { Write-LauncherLog 'aborted: user kept the running app'; exit 0 }
    $running | ForEach-Object { $_.CloseMainWindow() | Out-Null }
    $running | Wait-Process -Timeout 10 -ErrorAction SilentlyContinue
    Get-Process -Name 'claude' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Write-LauncherLog 'closed running Claude Desktop for local routing'
}

# Back up the current desktop profile so the other launchers keep their routing.
$backup = Join-Path $script:LogDir ('desktop-profile-backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.json')
& $script:Ocx claude desktop export $backup | Out-Null
$haveBackup = Test-Path $backup

& $script:Ocx claude desktop import $profile --apply | Out-Null
& $script:Ocx integration native claude-desktop on | Out-Null
Write-LauncherLog 'local profile applied (ollama default, lm-studio + deepseek routes)'

try {
    # Open Claude Code inside the desktop app (ocx wires the CLI auth for the handoff).
    if (Test-Path $claude) { & $script:Ocx claude --desktop } else { & $app }

    # Give the app a moment to appear, then wait until it is fully closed.
    $deadline = (Get-Date).AddSeconds(20)
    while ((Get-Date) -lt $deadline) {
        if (Get-Process -Name 'claude' -ErrorAction SilentlyContinue) { break }
        Start-Sleep -Milliseconds 500
    }
    Get-Process -Name 'claude' -ErrorAction SilentlyContinue | Wait-Process -ErrorAction SilentlyContinue
}
finally {
    & $script:Ocx integration native claude-desktop off | Out-Null
    if ($haveBackup) {
        & $script:Ocx claude desktop import $backup | Out-Null
        & $script:Ocx claude desktop apply | Out-Null
    }
    Write-LauncherLog 'claude desktop restored to native (previous profile re-imported)'
}