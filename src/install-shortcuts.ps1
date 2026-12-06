# install-shortcuts.ps1 - (re)create the desktop + Start Menu shortcuts for the LOCAL launchers.
param([string]$Root = 'C:\Tools\OpenCodeLaunch')

$ErrorActionPreference = 'Stop'
$sh = New-Object -ComObject WScript.Shell

$links = @(
    @{ Name='Claude Code - LOCAL';         Exe='ClaudeCode-LOCAL.exe';        Hint='Claude Code (terminal) on local models' },
    @{ Name='Claude Code Desktop - LOCAL'; Exe='ClaudeCodeDesktop-LOCAL.exe'; Hint='Claude Code (desktop app) on Ollama / LM Studio / DeepSeek' },
    @{ Name='Claude Desktop - LOCAL';      Exe='ClaudeDesktop-LOCAL.exe';     Hint='Claude Desktop app on local models' },
    @{ Name='Codex CLI - LOCAL';      Exe='Codex-LOCAL.exe';         Hint='Codex CLI (terminal) on local models' },
    @{ Name='ChatGPT App - LOCAL';    Exe='ChatGPT-LOCAL.exe';       Hint='ChatGPT desktop app on local models' }
)

$targets = @(
    [Environment]::GetFolderPath('Desktop'),
    (Join-Path ([Environment]::GetFolderPath('Programs')) 'LOCAL AI')
)

foreach ($dir in $targets) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    foreach ($l in $links) {
        $exe = Join-Path $Root ('bin\' + $l.Exe)
        if (-not (Test-Path $exe)) { throw "missing $exe" }
        $p = Join-Path $dir ($l.Name + '.lnk')
        $s = $sh.CreateShortcut($p)
        $s.TargetPath       = $exe
        $s.WorkingDirectory = $env:USERPROFILE
        $s.IconLocation     = "$exe,0"
        $s.Description      = $l.Hint
        $s.Save()
        Write-Output ('shortcut: ' + $p)
    }
}
