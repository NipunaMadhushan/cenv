#!/usr/bin/env bash
# Copyright 2026 NipunaMadhushan
# SPDX-License-Identifier: Apache-2.0
# Installs cenv and its shell completions.
#   ./install.sh                     installs to ~/.local (bin/cenv, share/... completions)
#   PREFIX=/usr/local ./install.sh   installs to /usr/local
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
PREFIX="${PREFIX:-$HOME/.local}"
BIN="$PREFIX/bin"
SHARE="$PREFIX/share"

mkdir -p "$BIN" "$SHARE/bash-completion/completions" "$SHARE/zsh/site-functions" "$SHARE/fish/vendor_completions.d"
install -m 0755 "$HERE/bin/cenv" "$BIN/cenv"
install -m 0644 "$HERE/completions/cenv.bash" "$SHARE/bash-completion/completions/cenv"
install -m 0644 "$HERE/completions/_cenv" "$SHARE/zsh/site-functions/_cenv"
install -m 0644 "$HERE/completions/cenv.fish" "$SHARE/fish/vendor_completions.d/cenv.fish"
echo "installed $BIN/cenv and completions in $SHARE"

case ":$PATH:" in
  *":$BIN:"*) ;;
  *) echo "note: $BIN is not on your PATH. Add this to your shell profile:"
     echo "  export PATH=\"$BIN:\$PATH\"" ;;
esac
echo "zsh: if completion doesn't load, add $SHARE/zsh/site-functions to your fpath."

echo "next: cenv init"
