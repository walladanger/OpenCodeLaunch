# Codex-LOCAL.ps1 - OpenAI Codex CLI routed through OpenCodex, native restored on exit.
# No param() block on purpose, so every argument is forwarded verbatim.
. (Join-Path $PSScriptRoot 'lib.ps1')

$Host.UI.RawUI.WindowTitle = 'Codex CLI  -  LOCAL (OpenCodex)'
Write-Host ''
Write-Host '  Codex CLI  |  LOCAL models via OpenCodex' -ForegroundColor Green
Write-Host '  native Codex is restored when this window closes' -ForegroundColor DarkGray

if (-not (Ensure-OpenCodex)) { return }
Start-OllamaIfNeeded

$codex = Get-CodexExe
if (-not $codex) { Write-Host 'codex.exe not found.' -ForegroundColor Red; Read-Host 'Enter to close'; return }

& $script:Ocx integration native codex on | Out-Null
Write-LauncherLog "codex routing on -> $codex"

# Default to a local model unless a model was passed explicitly.
$hasModel = $false
foreach ($a in $args) { if ($a -eq '-m' -or $a -eq '--model') { $hasModel = $true } }
$codexArgs = @()
if (-not $hasModel) { $codexArgs += @('-m', 'deepseek/deepseek-flash') }
$codexArgs += $args

try {
    & $codex @codexArgs
}
finally {
    & $script:Ocx integration native codex off | Out-Null
    Write-LauncherLog 'codex routing restored to native'
}
