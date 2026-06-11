#!/bin/bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")"/.. && pwd)"
ARCHIVE_DIR="$ROOT_DIR/archives"
STAMP="$(date +%Y%m%d-%H%M%S)"
SAFETY_DIR="$HOME/codex-pre-restore-$STAMP"
TMP_DIR="$(mktemp -d)"

cleanup() {
  rm -rf "$TMP_DIR"
}

trap cleanup EXIT

backup_path() {
  local src="$1"
  local dst="$2"

  if [ -e "$src" ]; then
    mkdir -p "$(dirname "$dst")"
    cp -R "$src" "$dst"
  fi
}

echo "Restoring Codex backup from: $ROOT_DIR"
echo "Safety backup will be saved to: $SAFETY_DIR"
echo
echo "Make sure Codex and the ChatGPT desktop app are closed before continuing."

mkdir -p "$HOME/.codex" "$HOME/Library/Application Support" "$SAFETY_DIR"

backup_path "$HOME/.codex/session_index.jsonl" "$SAFETY_DIR/.codex/session_index.jsonl"
backup_path "$HOME/.codex/archived_sessions" "$SAFETY_DIR/.codex/archived_sessions"
backup_path "$HOME/.codex/config.toml" "$SAFETY_DIR/.codex/config.toml"
backup_path "$HOME/.codex/.codex-global-state.json" "$SAFETY_DIR/.codex/.codex-global-state.json"
backup_path "$HOME/.codex/state_5.sqlite" "$SAFETY_DIR/.codex/state_5.sqlite"
backup_path "$HOME/.codex/state_5.sqlite-shm" "$SAFETY_DIR/.codex/state_5.sqlite-shm"
backup_path "$HOME/.codex/state_5.sqlite-wal" "$SAFETY_DIR/.codex/state_5.sqlite-wal"
backup_path "$HOME/.codex/attachments" "$SAFETY_DIR/.codex/attachments"
backup_path "$HOME/.codex/sessions" "$SAFETY_DIR/.codex/sessions"
backup_path "$HOME/Library/Application Support/com.openai.chat" "$SAFETY_DIR/Library/Application Support/com.openai.chat"

rm -rf "$HOME/.codex/sessions"
rm -rf "$HOME/.codex/archived_sessions"
rm -rf "$HOME/.codex/attachments"
rm -rf "$HOME/Library/Application Support/com.openai.chat"

tar -xzf "$ARCHIVE_DIR/codex-home-metadata.tar.gz" -C "$HOME"

cat "$ARCHIVE_DIR"/codex-sessions.tar.gz.part-* > "$TMP_DIR/codex-sessions.tar.gz"
tar -xzf "$TMP_DIR/codex-sessions.tar.gz" -C "$HOME"

tar -xzf "$ARCHIVE_DIR/com.openai.chat.tar.gz" -C "$HOME/Library/Application Support"

echo
echo "Restore complete."
echo "Previous local state backup: $SAFETY_DIR"
echo "If project chats do not open correctly, clone your repo to the same path used on the source Mac."
