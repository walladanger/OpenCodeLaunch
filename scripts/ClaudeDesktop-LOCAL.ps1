# ClaudeDesktop-LOCAL.ps1 - Claude Desktop routed through OpenCodex (gateway profile),
# isolated via --user-data-dir so official Claude Desktop can run side-by-side.
. (Join-Path $PSScriptRoot 'lib.ps1')

$app = 'C:\Users\Warwick\AppData\Local\Microsoft\WindowsApps\claude-desktop.exe'
$localProfileDir = 'C:\Tools\OpenCodeLaunch\claude-local-profile'
Write-LauncherLog 'Claude Desktop LOCAL: start (isolated profile)'

function Get-LocalClaudeProcesses {
    Get-CimInstance Win32_Process -Filter "Name like '%claude%'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -and $_.CommandLine -like "*$localProfileDir*" }
}

# If local-profile Claude Desktop is already running, just focus it without touching gateway state.
if (Get-LocalClaudeProcesses) {
    Write-LauncherLog 'Claude Desktop LOCAL already running - focusing existing window'
    Start-Process -FilePath $app -ArgumentList "--user-data-dir=$localProfileDir" -WindowStyle Normal
    exit 0
}

if (-not (Ensure-OpenCodex)) { exit 1 }
Start-OllamaIfNeeded
Start-LMStudioIfNeeded

# Only re-apply gateway profile when stale/drifted/disabled to keep startup instant.
$statusText = (& $script:Ocx claude desktop status 2>&1 | Out-String)
$needsApply = ($statusText -notmatch 'desiredEnabled:\s*true') -or
              ($statusText -notmatch 'stale:\s*false') -or
              ($statusText -notmatch 'drift:\s*false')

if ($needsApply) {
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
    Write-LauncherLog 'claude desktop profile applied (gateway)'
} else {
    Write-LauncherLog 'claude desktop gateway profile already current (skipped apply)'
}

$onOut = & $script:Ocx integration native claude-desktop on 2>&1
$onCode = $LASTEXITCODE
if ($onCode -ne 0) {
    $msg = ($onOut | Out-String).Trim()
    Write-LauncherLog "native claude-desktop on FAILED (exit $onCode): $msg"
    Add-Content -Path (Join-Path $script:LogDir 'launcher-errors.log') -Value ("$(Get-Date -Format 's')  ocx integration native claude-desktop on failed:`r`n$msg`r`n") -Encoding utf8
}

try {
    $proc = Start-Process -FilePath $app -ArgumentList "--user-data-dir=$localProfileDir" -WindowStyle Normal -PassThru
    Write-LauncherLog "claude desktop local started (PID $($proc.Id)); monitoring local profile"
    $proc.WaitForExit()
    # Wait for all isolated local-profile Claude processes to exit before turning gateway off.
    while (Get-LocalClaudeProcesses) {
        Start-Sleep -Seconds 2
    }
}
finally {
    if (-not (Get-LocalClaudeProcesses)) {
        & $script:Ocx integration native claude-desktop off | Out-Null
        Write-LauncherLog 'claude desktop restored to native'
    }
}
