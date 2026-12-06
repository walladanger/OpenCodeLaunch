#!/usr/bin/env python3
"""local-model-mcp — expose local LLM backends (Ollama, llama.cpp, LM Studio)
to Claude Desktop as MCP tools, so a native (Anthropic) Claude can call local
models on demand without routing the whole app through OpenCodex.

Stdio MCP server. Only dependency: the `mcp` package (already installed).
HTTP calls use the standard library only.
"""

import asyncio
import json
import urllib.request
import urllib.error

from mcp.server import Server
from mcp.server.stdio import stdio_server
import mcp.types as types

SERVER_NAME = "local-model-mcp"

BACKENDS = {
    "ollama": {
        "label": "Ollama",
        "list_url": "http://127.0.0.1:11434/api/tags",
        "chat_url": "http://127.0.0.1:11434/api/chat",
        "openai_style": False,
    },
    "llamacpp": {
        "label": "llama.cpp server",
        "list_url": "http://127.0.0.1:8080/v1/models",
        "chat_url": "http://127.0.0.1:8080/v1/chat/completions",
        "openai_style": True,
    },
    "lmstudio": {
        "label": "LM Studio",
        "list_url": "http://127.0.0.1:1234/v1/models",
        "chat_url": "http://127.0.0.1:1234/v1/chat/completions",
        "openai_style": True,
    },
}

server = Server(SERVER_NAME)


def _http_json(url, method="GET", body=None, timeout=8):
    """Small stdlib JSON HTTP helper. Returns parsed JSON or raises."""
    data = None
    headers = {"Content-Type": "application/json"}
    if body is not None:
        data = json.dumps(body).encode("utf-8")
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        raw = resp.read().decode("utf-8")
    return json.loads(raw)


def _list_models(backend):
    cfg = BACKENDS[backend]
    j = _http_json(cfg["list_url"])
    if cfg["openai_style"]:
        return [m.get("id", m.get("name", "?")) for m in j.get("data", [])]
    # Ollama /api/tags
    return [m.get("name") or m.get("model") for m in j.get("models", [])]


def _chat(backend, model, prompt, system, max_tokens):
    cfg = BACKENDS[backend]
    if cfg["openai_style"]:
        messages = []
        if system:
            messages.append({"role": "system", "content": system})
        messages.append({"role": "user", "content": prompt})
        body = {
            "model": model,
            "messages": messages,
            "max_tokens": max_tokens,
            "stream": False,
        }
        j = _http_json(cfg["chat_url"], method="POST", body=body, timeout=300)
        return j["choices"][0]["message"]["content"]
    # Ollama native API
    body = {
        "model": model,
        "prompt": prompt,
        "stream": False,
        "options": {"num_predict": max_tokens},
    }
    if system:
        body["system"] = system
    j = _http_json(cfg["chat_url"], method="POST", body=body, timeout=300)
    return j.get("response", "")


@server.list_tools()
async def list_tools() -> list[types.Tool]:
    return [
        types.Tool(
            name="list_local_models",
            description=(
                "List models available on the local LLM backends "
                "(Ollama, llama.cpp server, LM Studio)."
            ),
            inputSchema={
                "type": "object",
                "properties": {
                    "backend": {
                        "type": "string",
                        "enum": ["ollama", "llamacpp", "lmstudio"],
                        "description": "Which backend to query (omit for all).",
                    }
                },
            },
        ),
        types.Tool(
            name="chat_local_model",
            description=(
                "Send a chat prompt to a local model on Ollama, llama.cpp, "
                "or LM Studio and return its reply."
            ),
            inputSchema={
                "type": "object",
                "properties": {
                    "backend": {
                        "type": "string",
                        "enum": ["ollama", "llamacpp", "lmstudio"],
                        "description": "Backend to use.",
                    },
                    "model": {
                        "type": "string",
                        "description": "Model id on that backend.",
                    },
                    "prompt": {"type": "string"},
                    "system": {
                        "type": "string",
                        "description": "Optional system message.",
                    },
                    "max_tokens": {
                        "type": "integer",
                        "description": "Max tokens to generate (default 1024).",
                    },
                },
                "required": ["backend", "model", "prompt"],
            },
        ),
    ]


@server.call_tool()
async def call_tool(name: str, arguments: dict) -> list[types.TextContent]:
    try:
        if name == "list_local_models":
            backends = (
                [arguments["backend"]]
                if arguments.get("backend")
                else list(BACKENDS.keys())
            )
            out = {}
            for b in backends:
                try:
                    models = _list_models(b)
                    out[b] = {"backend": BACKENDS[b]["label"], "models": models}
                except Exception as exc:  # noqa: BLE001
                    out[b] = {"backend": BACKENDS[b]["label"], "error": str(exc)}
            return [types.TextContent(type="text", text=json.dumps(out, indent=2))]

        if name == "chat_local_model":
            backend = arguments["backend"]
            if backend not in BACKENDS:
                raise ValueError(f"unknown backend: {backend}")
            text = _chat(
                backend=backend,
                model=arguments["model"],
                prompt=arguments["prompt"],
                system=arguments.get("system"),
                max_tokens=int(arguments.get("max_tokens") or 1024),
            )
            return [types.TextContent(type="text", text=text)]

        raise ValueError(f"unknown tool: {name}")
    except Exception as exc:  # noqa: BLE001
        return [
            types.TextContent(
                type="text", text=f"local-model-mcp error: {exc!r}"
            )
        ]


async def main():
    async with stdio_server() as (read_stream, write_stream):
        await server.run(
            read_stream,
            write_stream,
            server.create_initialization_options(),
        )


if __name__ == "__main__":
    asyncio.run(main())
