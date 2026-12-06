# LOCAL AI launchers (v2)

Desktop + Start Menu shortcuts that run the real Claude / Codex / ChatGPT apps on
your own models through the OpenCodex proxy. The originals are untouched.

## The five shortcuts

| Shortcut | Opens | Routing |
|---|---|---|
| `Claude Code - LOCAL` | Claude Code in a terminal | `ocx claude`, defaults to `deepseek-v4-pro`; `/model` switches provider |
| `Claude Code Desktop - LOCAL` | Claude Code in the desktop app | Gateway profile from `profiles\ClaudeCodeDesktop-LOCAL.json`: defaults to `ollama/qwen3.8:27b`, with LM Studio and DeepSeek routes in the picker; previous profile restored on exit |
| `Codex CLI - LOCAL` | Codex CLI in a terminal | Codex config pointed at the proxy for the session, restored on exit; defaults to `deepseek/deepseek-flash` |
| `Claude Desktop - LOCAL` | Claude Desktop app (hidden console) | `ocx claude desktop apply` (four-family picker), restored on exit |
| `ChatGPT App - LOCAL` | ChatGPT desktop app (hidden console) | Codex config pointed at the proxy for the session, restored on exit |

Each has its own icon: the app's real logo with a coloured ring and an **L** badge,
so it cannot be confused with the original app icon at any size.

## Layout

```
bin\        the five launcher .exe files (each carries its own icon)
icons\      multi-resolution .ico (16-256 px) + preview PNGs
profiles\   gateway profiles applied by the desktop launchers
scripts\    lib.ps1 + one PowerShell script per app
src\        icon builder, C# shim template, build + install scripts
logs\       launcher-YYYYMMDD.log, launcher-errors.log, profile backups
```

`Claude Code Desktop - LOCAL` restarts a running Claude Desktop (with a prompt)
because the app reads its gateway profile only at startup. When the app closes,
the launcher re-imports the backed-up profile and restores native routing.

## Rebuild

```powershell
powershell -File src\make-icons.ps1        # icons
powershell -File src\build-launchers.ps1   # compile bin\*.exe
powershell -File src\install-shortcuts.ps1 # desktop + Start Menu shortcuts
```

## The proxy

The launchers start `ocx start` on port 10100 if it is not already running.
A logon task (`opencodex-proxy`) normally keeps it warm.

Note: the scheduler wrapper `ocx service` generates cannot start a compiled
`ocx.exe` install (it bakes `B:\~BUN\cli\index.ts`). Editing that wrapper makes
`ocx integration native ...` refuse to write ("ownership could not be proven"),
so it is left as generated and the proxy is started on demand instead.

## Uninstall

Delete the five shortcuts from the Desktop and `Start Menu\Programs\LOCAL AI`,
then remove this folder. The previous build is archived in
`_uninstalled-old-version\`.
