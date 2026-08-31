# Codebase Memory access for AI agents

Get Estimates is indexed as the Codebase Memory project:

`C-Users-laiba-OneDrive-Desktop-Get-Estimates`

## Supported clients on this workstation

- Codex: configured in the user Codex MCP settings with session and subagent hooks.
- Claude Code and compatible clients: configured through the repository `.mcp.json`.
- Cursor: configured through `.cursor/mcp.json`.
- Gemini CLI: configured through `.gemini/settings.json`.
- OpenCode and VS Code: configured in their user-level MCP settings.

Restart an already-open AI client after pulling these settings so it reloads its MCP servers. The first structural query should call `list_projects`, followed by `index_status`.

The repository includes the official persistent artifact `.codebase-memory/graph.db.zst`. Codebase Memory can use this compressed graph to bootstrap another workstation or AI client without performing the initial full repository scan. The MCP configurations resolve the installed runtime through `%LOCALAPPDATA%`, so they are not tied to one Windows username.

## Recommended query workflow

1. Use `search_graph` to locate a function, class, route, file, or module.
2. Use `trace_path` in both directions for caller and dependency impact.
3. Use `get_code_snippet` for the exact source behind a graph result.
4. Use `check_index_coverage` for the affected paths and fall back to targeted source search where coverage is partial.
5. Use `detect_changes` before completing a change-impact review.

## Available GitHub project graphs

The local MCP server currently exposes five independently selectable projects:

The machine-readable authority is [`codebase-memory.registry.json`](../codebase-memory.registry.json), validated against [`codebase-memory-registry.schema.json`](codebase-memory-registry.schema.json). AI agents should read the registry before multi-repository work and then confirm live state with `list_projects` and `index_status`.

| Repository | Codebase Memory project | Nodes | Edges |
| --- | --- | ---: | ---: |
| `Safikhirki/Get-Estimates` | `C-Users-laiba-OneDrive-Desktop-Get-Estimates` | 25,071 | 101,937 |
| `Safikhirki/AIVA` | `C-Users-laiba-OneDrive-Desktop-Codebase-Memory-Repositories-AIVA` | 10,002 | 43,483 |
| `Safikhirki/ERP_CCC` | `C-Users-laiba-OneDrive-Desktop-Codebase-Memory-Repositories-ERP_CCC` | 19,343 | 53,015 |
| `Safikhirki/Homli-OS` | `C-Users-laiba-OneDrive-Desktop-Homli-OS` | 1,681 | 4,728 |
| `Safikhirki/get-estimates-packages` | `C-Users-laiba-OneDrive-Desktop-Codebase-Memory-Repositories-get-estimates-packages` | 20,250 | 78,397 |

All five status checks returned `ready`. Coverage remains best-effort: Get Estimates reports 22 partially parsed files, AIVA 6, ERP_CCC 111 plus 2 skipped oversized SQL files, Homli-OS 20, and get-estimates-packages 93. Agents must call `check_index_coverage` and read flagged source ranges before exhaustive or absence claims.

## Access boundary

The local MCP graph is the current agent-readable source of structural knowledge. The Firebase deployment at `https://get-estimates-code-graph.web.app` is a protected browser snapshot and is not a public source repository. Its access key must remain outside Git.

Treat `.codebase-memory/graph.db.zst` as internal engineering data. It contains repository-derived structural knowledge and should be shared only with people and AI environments authorized to work on Get Estimates.
