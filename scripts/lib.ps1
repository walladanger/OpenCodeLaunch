# lib.ps1 - shared helpers for the "LOCAL" launchers (v2)
$ErrorActionPreference = 'SilentlyContinue'

$script:Ocx     = 'C:\Program Files\OpenCodex\ocx.exe'
$script:Proxy   = 'http://127.0.0.1:10100'
$script:LogDir  = Join-Path (Split-Path $PSScriptRoot -Parent) 'logs'
New-Item -ItemType Directory -Force -Path $script:LogDir | Out-Null
try { Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop } catch { }

function Write-LauncherLog([string]$msg) {
    $f = Join-Path $script:LogDir ('launcher-' + (Get-Date -Format 'yyyyMMdd') + '.log')
    "[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $msg | Add-Content -Path $f -Encoding utf8
}

function Test-Proxy {
    try { Invoke-WebRequest -Uri "$($script:Proxy)/healthz" -TimeoutSec 2 -UseBasicParsing | Out-Null; return $true }
    catch { return $false }
}

function Wait-Proxy([int]$Seconds = 90) {
    $end = (Get-Date).AddSeconds($Seconds)
    while ((Get-Date) -lt $end) {
        if (Test-Proxy) { return $true }
        Start-Sleep -Milliseconds 750
    }
    return $false
}

function Ensure-OpenCodex {
    if (Test-Proxy) { return $true }
    Write-LauncherLog 'proxy down - starting'
    Start-Process -FilePath $script:Ocx -ArgumentList 'start' -WindowStyle Hidden
    $ok = Wait-Proxy 90
    Write-LauncherLog ("proxy " + $(if ($ok) { 'up' } else { 'FAILED to start' }))
    if (-not $ok) {
        [System.Windows.Forms.MessageBox]::Show(
            "OpenCodex proxy did not start on port 10100.`n`nTry running:  ocx start",
            'Local launcher', 'OK', 'Warning') | Out-Null
    }
    return $ok
}

function Get-CodexExe {
    $candidates = Get-ChildItem 'C:\Users\Warwick\AppData\Local\OpenAI\Codex\bin' -Directory -ErrorAction SilentlyContinue |
        ForEach-Object { Join-Path $_.FullName 'codex.exe' } |
        Where-Object { Test-Path $_ } |
        Sort-Object { (Get-Item $_).LastWriteTime } -Descending
    return $candidates | Select-Object -First 1
}

function Start-OllamaIfNeeded {
    try { Invoke-WebRequest -Uri 'http://127.0.0.1:11434' -TimeoutSec 2 -UseBasicParsing | Out-Null; return }
    catch {
        $app = 'C:\Users\Warwick\AppData\Local\Programs\Ollama\ollama app.exe'
        if (Test-Path $app) { Start-Process -FilePath $app; Write-LauncherLog 'started Ollama' }
    }
}

function Start-LMStudioIfNeeded {
    try { Invoke-WebRequest -Uri 'http://127.0.0.1:1234/v1/models' -TimeoutSec 2 -UseBasicParsing | Out-Null; return }
    catch {
        $app = 'C:\Users\Warwick\AppData\Local\Programs\LM Studio\LM Studio.exe'
        if (Test-Path $app) {
            Start-Process -FilePath $app
            Write-LauncherLog 'started LM Studio'
            $end = (Get-Date).AddSeconds(30)
            while ((Get-Date) -lt $end) {
                try { Invoke-WebRequest -Uri 'http://127.0.0.1:1234/v1/models' -TimeoutSec 2 -UseBasicParsing | Out-Null; return }
                catch { Start-Sleep -Milliseconds 1000 }
            }
            Write-LauncherLog 'LM Studio server not up yet (continuing anyway)'
        }
    }
}
