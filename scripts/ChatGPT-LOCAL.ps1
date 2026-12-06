# ChatGPT-LOCAL.ps1 - ChatGPT desktop app routed through OpenCodex,
# native restored when the app closes.
. (Join-Path $PSScriptRoot 'lib.ps1')

$app = 'C:\Users\Warwick\AppData\Local\Microsoft\WindowsApps\chatgpt-desktop.exe'
Write-LauncherLog 'ChatGPT LOCAL: start'

if (-not (Ensure-OpenCodex)) { exit 1 }
Start-OllamaIfNeeded

& $script:Ocx integration native codex on | Out-Null
Write-LauncherLog 'codex/app routing on'

try {
    & $app
}
finally {
    & $script:Ocx integration native codex off | Out-Null
    Write-LauncherLog 'routing restored to native'
}
