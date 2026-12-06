# ClaudeCode-LOCAL.ps1 - Claude Code (terminal) routed through OpenCodex.
# Pick DeepSeek / Ollama / llama.cpp / LM Studio / any provider in the /model picker.
# No param() block on purpose: with one, args like -p get bound to PowerShell
# common parameters instead of being forwarded to Claude Code.
. (Join-Path $PSScriptRoot 'lib.ps1')

$Host.UI.RawUI.WindowTitle = 'Claude Code  -  LOCAL (OpenCodex)'
Write-Host ''
Write-Host '  Claude Code  |  LOCAL models via OpenCodex' -ForegroundColor Magenta
Write-Host ('  proxy: ' + $(if (Test-Proxy) { 'running' } else { 'starting...' })) -ForegroundColor DarkGray

Ensure-OpenCodex | Out-Null
Start-OllamaIfNeeded

# Default to a local model so this window never falls back to Anthropic.
# Anything the user already exported wins, and /model still switches at runtime.
if (-not $env:ANTHROPIC_MODEL) { $env:ANTHROPIC_MODEL = 'deepseek-v4-pro' }

& $script:Ocx claude @args
