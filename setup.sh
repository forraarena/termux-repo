#!/usr/bin/env bash
set -euo pipefail

PREFIX="${PREFIX:-/data/data/com.termux/files/usr}"
LIST_DIR="${PREFIX}/etc/apt/sources.list.d"
mkdir -p "$LIST_DIR"

echo "deb [trusted=yes] https://forraarena.github.io/termux-repo stable main" > "${LIST_DIR}/renpy-suite.list"

if command -v pkg >/dev/null 2>&1; then
  pkg update -y
  echo ""
  echo "Done! Now run: pkg install renpy-suite ersh"
else
  echo "Added ${LIST_DIR}/renpy-suite.list"
fi
