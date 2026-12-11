#!/bin/bash
# Build and install the LiNk-NY fork of the Air R formatter (Linux / Mac)
#
# The fork (https://github.com/LiNk-NY/air, branch main) adds to posit-dev/air:
#   - no braces added around single-call or one-line if/else branches
#   - a function's `{` stays on its own line when written that way
#
# What it does:
#   1. clones the fork to $AIR_SRC (default ~/gh/air), or updates it
#   2. builds it with cargo (needs rustup: https://rustup.rs)
#   3. copies the binary to ~/.local/bin/air, keeping any existing binary
#      as ~/.local/bin/air.bak
#   4. copies air.toml from this repository to ~/air.toml, if there is none
#
# usage:
#   ./install-air-fork.sh            # build and install fork main
#   ./install-air-fork.sh <ref>      # build a branch, tag or commit instead
#
# With no <ref>, the local `main` branch is fast-forwarded to fork/main and
# left checked out; the script stops if local `main` has diverged. With a
# <ref>, that ref is checked out as a detached HEAD so no branch moves.
#
# Re-run to pick up new commits on the fork. Running the official Air
# installer afterwards replaces ~/.local/bin/air with the official release.

set -euo pipefail

FORK_URL="https://github.com/LiNk-NY/air.git"
UPSTREAM_URL="https://github.com/posit-dev/air.git"
REF="${1:-}"
AIR_SRC="${AIR_SRC:-$HOME/gh/air}"
BIN_DIR="${AIR_BIN_DIR:-$HOME/.local/bin}"
CONFIG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! command -v cargo >/dev/null 2>&1; then
    echo "cargo not found. Install Rust first:" >&2
    echo "  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh" >&2
    exit 1
fi

# 1. get the source
if [ -d "$AIR_SRC/.git" ]; then
    echo "Updating $AIR_SRC"
    git -C "$AIR_SRC" remote get-url fork >/dev/null 2>&1 ||
        git -C "$AIR_SRC" remote add fork "$FORK_URL"
    git -C "$AIR_SRC" fetch fork
else
    echo "Cloning $FORK_URL to $AIR_SRC"
    mkdir -p "$(dirname "$AIR_SRC")"
    git clone --origin fork "$FORK_URL" "$AIR_SRC"
    git -C "$AIR_SRC" remote add origin "$UPSTREAM_URL"
fi

if [ -n "$(git -C "$AIR_SRC" status --porcelain --untracked-files=no)" ]; then
    echo "$AIR_SRC has uncommitted changes; commit or stash them first." >&2
    exit 1
fi
if [ -z "$REF" ]; then
    # build fork main on the local main branch
    if git -C "$AIR_SRC" show-ref --verify --quiet refs/heads/main; then
        git -C "$AIR_SRC" switch main
    else
        git -C "$AIR_SRC" switch -c main --track fork/main
    fi
    if ! git -C "$AIR_SRC" merge --ff-only fork/main; then
        echo "Local main in $AIR_SRC has diverged from fork/main;" \
            "reconcile it or pass a ref." >&2
        exit 1
    fi
else
    git -C "$AIR_SRC" checkout --detach "$REF"
fi

# 2. build (rust-toolchain.toml in the repo selects the Rust version)
(cd "$AIR_SRC" && cargo build --release --package air)

# 3. install
mkdir -p "$BIN_DIR"
if [ -f "$BIN_DIR/air" ] && ! cmp -s "$BIN_DIR/air" "$AIR_SRC/target/release/air"; then
    cp -v "$BIN_DIR/air" "$BIN_DIR/air.bak"
fi
cp -v "$AIR_SRC/target/release/air" "$BIN_DIR/air"

# 4. personal style settings
if [ -f "$CONFIG_DIR/air.toml" ] && [ ! -e "$HOME/air.toml" ]; then
    cp -v "$CONFIG_DIR/air.toml" "$HOME/air.toml"
fi

echo
echo "Installed air $(git -C "$AIR_SRC" rev-parse --short HEAD) to $BIN_DIR/air"
case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) echo "Note: $BIN_DIR is not on PATH." ;;
esac
cat <<'EOF'

Editors bundle their own (official) air. To use this build instead:
  Positron / VS Code settings.json:  "air.executableStrategy": "environment"
  RStudio: see air-rstudio-wrapper.sh
EOF
