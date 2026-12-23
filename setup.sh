#!/usr/bin/env bash
#
# setup.sh -- one-command prerequisite installer for the agentic-template.
#
# Prepare the native Rust host, install locked frontend dependencies and
# assemble the two local MASM packages.
# Safe to re-run. Does not modify shell rc files and never escalates privileges.

set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

info()   { printf "%s\n" "$*"; }
header() { printf "\n[%s/6] %s\n" "$1" "$2"; }
fail()   { printf "setup.sh: %s\n" "$*" >&2; exit 1; }
have()   { command -v "$1" >/dev/null 2>&1; }

# Source ~/.cargo/env so freshly-installed tools land on PATH for this run.
source_cargo_env() {
  if [ -f "$HOME/.cargo/env" ]; then
    # shellcheck source=/dev/null
    . "$HOME/.cargo/env"
  fi
}

check_or_install_rust() {
  if have cargo && have rustc; then
    have rustup || fail "step 1/6: rustup is required to select the pinned host toolchain"
    info "Rust found"
    return 0
  fi
  info "Rust not found. Installing via rustup (non-interactive, --no-modify-path)."
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
    | sh -s -- -y --default-toolchain stable --no-modify-path \
    || fail "step 1/6: rustup installer failed"
  source_cargo_env
  have cargo || fail "step 1/6: cargo not on PATH after rustup install (expected ~/.cargo/bin)"
  info "Rust installed: $(rustc --version)"
}

check_project() {
  local project="$SCRIPT_DIR/project-template"
  [ -f "$project/integration/src/bin/assemble.rs" ] \
    || fail "step 2/6: missing MASM assembler. Check the project-template sources."
  [[ "$(cd "$project" && rustc --version)" == "rustc 1.100.1 "* ]] \
    || fail "step 2/6: expected the project's Rust 1.100.1 toolchain"
}

check_node() {
  have node || fail "step 3/6: Node.js not found. Install Node 24 from https://nodejs.org/ and re-run setup.sh."
  bash "$SCRIPT_DIR/scripts/check-node.sh"
  info "Node.js found: $(node --version)"
}

check_or_install_yarn() {
  if have yarn; then
    local version major
    version="$(yarn --version)"
    major="${version%%.*}"
    if [ "$major" != "1" ]; then
      fail "step 4/6: agentic-template requires Yarn v1; you have $version. See https://classic.yarnpkg.com/ for v1 install instructions."
    fi
    info "Yarn found: $version"
    return 0
  fi
  if ! have npm; then
    fail "step 4/6: npm is required to install Yarn but was not found. Re-install Node.js 24 to provide it."
  fi
  info "Yarn not found. Installing Yarn v1 via 'npm install -g yarn@1.22.22'."
  npm install -g yarn@1.22.22 || fail "step 4/6: npm install -g yarn@1.22.22 failed"
  info "Yarn installed: $(yarn --version)"
}

install_frontend_deps() {
  local fe_dir="$SCRIPT_DIR/frontend-template"
  if [ ! -d "$fe_dir" ]; then
    fail "step 5/6: $fe_dir not found. Did you clone with --recurse-submodules?"
  fi
  ( cd "$fe_dir" && yarn install --frozen-lockfile ) \
    || fail "step 5/6: yarn install failed in frontend-template"
  # The package prepare hook tolerates errors; setup must establish usable context.
  ( cd "$fe_dir" && yarn miden-skills sync ) \
    || fail "step 5/6: SDK context sync failed; inspect installed packages"
}

build_contracts() {
  ( cd "$SCRIPT_DIR/project-template" && cargo run --release --locked --bin assemble ) \
    || fail "step 6/6: could not assemble the counter and increment note"
}

print_path_advice_if_needed() {
  case ":$PATH:" in
    *":$HOME/.cargo/bin:"*) return 0 ;;
  esac
  printf "\nNote: ~/.cargo/bin is not in your PATH. Add this line to your shell rc to make Cargo available in new shells:\n  export PATH=\"\$HOME/.cargo/bin:\$PATH\"\n"
}

main() {
  header 1 "Checking Rust toolchain"
  check_or_install_rust
  header 2 "Checking MASM project and host Rust"
  check_project
  header 3 "Checking Node.js"
  check_node
  header 4 "Checking Yarn"
  check_or_install_yarn
  header 5 "Installing frontend dependencies"
  install_frontend_deps
  header 6 "Building contracts"
  build_contracts
  print_path_advice_if_needed
  printf "\nsetup.sh: complete\n"
}

main "$@"
