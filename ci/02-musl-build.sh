#!/usr/bin/env bash
# Optional script: Build sysMaster with musl target
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=ci/common_function
source "$SCRIPT_DIR/common_function"

echo "==> (Optional) Building sysMaster with musl..."

# Skip the musl build when no build-related files changed: it is a
# compile-only verification with no downstream artifact consumer, and a
# full musl target build costs ~13 minutes from scratch. Fail safe to a
# full build when origin/master is unavailable (e.g. first build).
# Build-related means dependency/config files, the toolchain pin, and
# the scripts that define this build itself.
if git rev-parse --verify origin/master &>/dev/null; then
    # grep reads the whole diff on purpose (no -q): an early-exiting
    # grep -q gets git diff killed by SIGPIPE, and 'set -o pipefail'
    # plus the outer '!' would turn that into a wrong skip decision.
    if ! git diff --name-only origin/master | grep -E '(Cargo\.toml|Cargo\.lock|build\.rs)$|(^|/)\.cargo/|(^|/)(ci/(02-musl-build\.sh|common_function)|rust-toolchain)' >/dev/null; then
        echo "==> No build-related changes, skipping musl build."
        exit 0
    fi
fi

# Install musl-gcc if not already installed
install_packages "musl-gcc"

# Get system architecture
arch=$(uname -m)

# Add musl target to Rust
echo "==> Adding musl target for $arch..."
rustup target add "$arch-unknown-linux-musl"

# Build with musl target
echo "==> Building with musl target..."
cargo build --all --features "default" --target="$arch-unknown-linux-musl"

echo "==> musl build completed successfully."
