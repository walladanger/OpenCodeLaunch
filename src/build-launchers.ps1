# build-launchers.ps1 - compile the four LOCAL launcher EXEs and (re)create shortcuts.
param([string]$Root = 'C:\Tools\OpenCodeLaunch')

$ErrorActionPreference = 'Stop'
$csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $csc)) { throw "csc.exe not found at $csc" }

$bin     = Join-Path $Root 'bin'
$icons   = Join-Path $Root 'icons'
New-Item -ItemType Directory -Force -Path $bin | Out-Null

$template = Get-Content (Join-Path $Root 'src\launcher.cs.template') -Raw

$apps = @(
    @{ Exe='ClaudeCode-LOCAL';        Script='ClaudeCode-LOCAL.ps1';        Icon='ClaudeCode-LOCAL.ico';        Hidden=$false },
    @{ Exe='ClaudeCodeDesktop-LOCAL'; Script='ClaudeCodeDesktop-LOCAL.ps1'; Icon='ClaudeCodeDesktop-LOCAL.ico'; Hidden=$true  },
    @{ Exe='ClaudeDesktop-LOCAL';     Script='ClaudeDesktop-LOCAL.ps1';     Icon='ClaudeDesktop-LOCAL.ico';     Hidden=$true  },
    @{ Exe='Codex-LOCAL';         Script='Codex-LOCAL.ps1';         Icon='Codex-LOCAL.ico';         Hidden=$false },
    @{ Exe='ChatGPT-LOCAL';       Script='ChatGPT-LOCAL.ps1';       Icon='ChatGPT-LOCAL.ico';       Hidden=$true  }
)

$build = Join-Path $Root 'src\_build'
New-Item -ItemType Directory -Force -Path $build | Out-Null

foreach ($a in $apps) {
    $scriptPath = Join-Path $Root ('scripts\' + $a.Script)
    $src = $template.Replace('__SCRIPT__', $scriptPath).Replace('__HIDDEN__', $(if ($a.Hidden) { 'true' } else { 'false' }))
    $cs  = Join-Path $build ($a.Exe + '.cs')
    Set-Content -Path $cs -Value $src -Encoding UTF8

    $out  = Join-Path $bin ($a.Exe + '.exe')
    $ico  = Join-Path $icons $a.Icon
    $args = @('/nologo', '/target:winexe', '/optimize+', ('/win32icon:' + $ico), ('/out:' + $out), $cs)
    & $csc @args
    if ($LASTEXITCODE -ne 0) { throw "compile failed: $($a.Exe)" }
    Write-Output ('built ' + $out)
}
