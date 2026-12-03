#!/usr/bin/env bash
# Copyright 2026 NipunaMadhushan
# SPDX-License-Identifier: Apache-2.0
# Installs cenv into a bin folder on your PATH.
#   ./install.sh                 installs to ~/.local/bin
#   PREFIX=/usr/local ./install.sh   installs to /usr/local/bin
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
PREFIX="${PREFIX:-$HOME/.local}"
BIN="$PREFIX/bin"

mkdir -p "$BIN"
install -m 0755 "$HERE/bin/cenv" "$BIN/cenv"
echo "installed $BIN/cenv"

case ":$PATH:" in
  *":$BIN:"*) ;;
  *) echo "note: $BIN is not on your PATH. Add this to your shell profile:"
     echo "  export PATH=\"$BIN:\$PATH\"" ;;
esac

echo "next: cenv init"
