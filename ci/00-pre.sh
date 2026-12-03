#!/usr/bin/env bash
# Pre-installation script: Set up build environment
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=ci/common_function
source "$SCRIPT_DIR/common_function"

contains_chinese

# Install required packages using common function
required_packages=("gcc" "openssl-libs" "python3-pip" "python3" "python3-devel" "clang" "clang-devel" "libblkid-devel" "kmod-devel" "libselinux-devel")
install_packages "${required_packages[@]}"

# Check if cargo is installed
if ! cargo -v &>/dev/null; then
    echo "==> Installing Rust toolchain..."
    export RUSTUP_DIST_SERVER=https://mirrors.ustc.edu.cn/rust-static
    export RUSTUP_UPDATE_ROOT=https://mirrors.ustc.edu.cn/rust-static/rustup
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs -o rustlang.sh
    sh rustlang.sh -y --default-toolchain none
    rm -rf rustlang.sh
fi

# Source cargo environment
# shellcheck source=/dev/null
source "$HOME/.cargo/env"

# Set default Rust toolchain
if ! rustup default "$rust_vendor" 2>/dev/null; then
    echo "==> Installing Rust $rust_vendor..."
    rustup install "$rust_vendor"
    rustup default "$rust_vendor"
fi

# Pick a crates.io-index mirror that actually serves git fetches. The
# candidates are probed with a real git ls-remote because HTTP latency
# cannot distinguish a live git repo from a shut-down mirror's 404 page
# (Rust 1.57 only supports git-protocol indexes, not sparse ones).
crate_names=(
    "https://rsproxy.cn/git/crates.io-index.git"
    "https://mirrors.tuna.tsinghua.edu.cn/git/crates.io-index.git"
    "https://mirrors.sjtug.sjtu.edu.cn/git/crates.io-index"
    "https://mirrors.ustc.edu.cn/crates.io-index"
    "https://github.com/rust-lang/crates.io-index"
)
if ! fastest_source=$(probe_git_urls "${crate_names[@]}"); then
    echo "==> Warning: no crates.io-index mirror probed OK, using GitHub official"
    fastest_source="https://github.com/rust-lang/crates.io-index"
fi
echo "==> Using cargo source: $fastest_source"

# Configure cargo to use the probed mirror
mkdir -p ~/.cargo
cat << EOF > ~/.cargo/config
[source.crates-io]
registry = "https://github.com/rust-lang/crates.io-index"

# Use the probed source
replace-with = 'replace'

[source.replace]
registry = "$fastest_source"

[net]
git-fetch-with-cli = true
EOF

# Find a GitHub mirror that can serve real git fetches: probe each
# candidate in order with a real git operation, since ping latency does
# not prove a mirror can serve git fetches and a 504 from it breaks
# pre-commit
sources=("https://gitclone.com/github.com/" "https://521github.com/" "https://gh.api.99988866.xyz/https://github.com/" "https://github.com/")
url=""
for s in "${sources[@]}"; do
    echo "==> Probing GitHub mirror: $s"
    if GIT_TERMINAL_PROMPT=0 timeout 60 git ls-remote "${s}pre-commit/pre-commit-hooks.git" HEAD &>/dev/null; then
        url="$s"
        break
    fi
    echo "==> GitHub mirror '$s' failed git probe, trying next..."
done
if [[ -z "$url" ]]; then
    echo "==> All GitHub mirrors failed git probe, using https://github.com/ directly"
    url="https://github.com/"
fi

git config --global url."${url}".insteadOf "https://github.com/"
echo "==> Using GitHub mirror: $url"

# Find fastest PyPI mirror
pipurls=("https://pypi.tuna.tsinghua.edu.cn/simple" "http://mirrors.aliyun.com/pypi/simple/" "https://pypi.mirrors.ustc.edu.cn/simple/" "http://pypi.sdutlinux.org/" "http://pypi.douban.com/simple/")
url=$(test_fasturl "${pipurls[@]}")

if [[ $url =~ ^https?://([^/]+) ]]; then
    domain="${BASH_REMATCH[1]}"
    pip config set global.index-url "$url"
    pip config set global.trusted-host "$domain"
    echo "==> Using PyPI mirror: $url"
fi

# Install pre-commit for local development
echo "==> Installing pre-commit and codespell..."
pip3 install --user pre-commit codespell
export PATH="$HOME/.local/bin:$PATH"

# Fetch a healthy libclang from PyPI: the distro clang-12 libclang exposes a
# 32-bit target layout to libclang clients (pointer width 4, no __x86_64__
# predefined macro), which breaks every bindgen build script regardless of
# the arguments passed; the manylinux wheel (official LLVM build) is
# self-contained and only needs old glibc, so bindgen always gets a sane
# libclang. pip auto-selects the wheel matching the current architecture.
if [[ ! -f "$HOME/libclang-bin/libclang.so" ]]; then
    rm -rf /tmp/libclang-whl
    if pip3 download libclang==17.0.6 --no-deps -d /tmp/libclang-whl &>/dev/null; then
        python3 -m zipfile -e /tmp/libclang-whl/libclang-*.whl /tmp/libclang-whl/unpacked
        so_file=$(find /tmp/libclang-whl/unpacked -name libclang.so | head -1)
        if [[ -n "$so_file" ]]; then
            mkdir -p "$HOME/libclang-bin"
            mv "$so_file" "$HOME/libclang-bin/libclang.so"
            echo "==> Healthy libclang installed to $HOME/libclang-bin"
        else
            echo "==> Warning: no libclang.so found inside the wheel" >&2
        fi
        rm -rf /tmp/libclang-whl
    else
        echo "==> Warning: libclang wheel download failed, bindgen may misbehave" >&2
    fi
fi

# Export LIBCLANG_PATH through cargo's [env] config as well: cargo injects
# it into every process it spawns (build scripts, rustc), no matter which
# environment cargo itself was invoked from (e.g. pre-commit hooks), so the
# broken distro libclang can never be picked up by fallback searching.
if [[ -f "$HOME/libclang-bin/libclang.so" ]] &&
   ! grep -q '^\[env\]' "$HOME/.cargo/config" 2>/dev/null; then
    cat >> "$HOME/.cargo/config" << EOF

[env]
LIBCLANG_PATH = "$HOME/libclang-bin"
EOF
    echo "==> LIBCLANG_PATH exported via cargo [env] config"
fi

# Initialize pre-commit
echo "==> Initializing pre-commit hooks..."
git config --global init.templateDir ~/.git-template
pre-commit init-templatedir ~/.git-template
pre-commit install

echo "==> Pre-installation completed successfully."
