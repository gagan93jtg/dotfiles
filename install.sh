#!/usr/bin/env bash
# Symlink every tracked dotfile into $HOME. Existing files are moved to <file>.bak.
set -euo pipefail
cd "$(dirname "$0")"
git ls-files | grep -vE '^(README.md|install.sh|secrets.zsh.example|\.gitignore)$' | while read -r f; do
  target="$HOME/$f"
  mkdir -p "$(dirname "$target")"
  if [ -e "$target" ] && [ ! -L "$target" ]; then mv "$target" "$target.bak"; fi
  ln -sfn "$PWD/$f" "$target"
  echo "linked $f"
done
[ -f "$HOME/.secrets.zsh" ] || echo "Create ~/.secrets.zsh from secrets.zsh.example"
