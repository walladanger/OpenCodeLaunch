# local-ai-stack

A self-hosted replacement for Anthropic's hosted plugin/skill catalog, scoped to
**local models** (Ollama, llama.cpp server, LM Studio).

## Contents

- `skills/local-models/SKILL.md` — an agent skill describing how to use the local
  backends (HTTP endpoints + MCP tools).
- `mcp/` → the `local-model-mcp` stdio MCP server lives at
  `C:\Tools\OpenCodeLaunch\local-model-mcp\server.py` (registered in Claude
  Desktop's `claude_desktop_config.json` and in this plugin's `mcpServers`).
- `.claude-plugin/plugin.json` — plugin manifest.
- `.claude-plugin/marketplace.json` — your personal marketplace manifest, so this
  folder can be installed as a plugin catalog.

## Install as a plugin

From Claude Code:

```
/plugin marketplace add C:\Tools\OpenCodeLaunch\local-ai-stack\.claude-plugin\marketplace.json
/plugin install local-ai-stack@local-ai-stack
```

## What it gives you

With native Claude Desktop you get full plugins/skills, and this plugin adds
`list_local_models` / `chat_local_model` tools so Claude can call local models
as tools — local models become helpers without routing the whole app through a
proxy.
