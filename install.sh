#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${HOME}/.local/bin"
TARGET="${TARGET_DIR}/lid-awake"

mkdir -p "$TARGET_DIR"
chmod +x "${PROJECT_DIR}/bin/lid-awake"
ln -sf "${PROJECT_DIR}/bin/lid-awake" "$TARGET"

printf 'Installed lid-awake at %s\n' "$TARGET"
printf 'If needed, add this to your shell config: export PATH="$HOME/.local/bin:$PATH"\n'
