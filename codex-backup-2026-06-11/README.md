# Codex Backup

This backup was created on `2026-06-11` from this Mac to move Codex chat history, pinned chats, and project-linked chat state to another computer through GitHub.

## What is included

- `archives/codex-home-metadata.tar.gz`
  Selected `~/.codex` metadata:
  `session_index.jsonl`, `state_5.sqlite*`, `archived_sessions/`, `attachments/`, `config.toml`, and `.codex-global-state.json`
- `archives/codex-sessions.tar.gz.part-*`
  Split archive of `~/.codex/sessions/` containing the full Codex thread logs
- `archives/com.openai.chat.tar.gz`
  Desktop app state from `~/Library/Application Support/com.openai.chat`, including pinned items and project conversation data
- `scripts/restore_codex_backup.sh`
  Restore helper for the other Mac

## Snapshot summary

- Codex threads in `state_5.sqlite`: `10`
- Active threads: `9`
- Archived threads: `1`
- Pinned item stores found: `2`
- Project stores found: `2`

## GitHub steps

1. Commit this whole `codex-backup-2026-06-11/` folder to a private GitHub repo.
2. Clone that repo on the other Mac.
3. Close Codex and the ChatGPT desktop app on the other Mac.
4. Run:

```bash
cd /path/to/cloned/repo/codex-backup-2026-06-11
chmod +x scripts/restore_codex_backup.sh
./scripts/restore_codex_backup.sh
```

## Important notes

- This backup does **not** include login/auth files such as `~/.codex/auth.json`. You will likely need to sign in again on the other Mac.
- Project paths are stored as absolute paths in parts of the local state. If possible, clone your repo to the same path on the other Mac for the smoothest restore.
- The restore script creates a safety backup of the target Mac's current local Codex state before replacing anything.
- These archives contain private chat history and local app state. Keep the GitHub repo private.
