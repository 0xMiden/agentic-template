#!/usr/bin/env bash
# Explicit stages; never submit network transactions or start services implicitly.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
fail() { printf '%s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null || fail "Missing $1; see docs/agent-first-v019.md"; }
run_integration() {
  need cargo
  cd project-template/integration
  cargo "$@"
}
case "${1:-doctor}" in
  doctor)
    need git
    for item in 'project-template d179ff9589ba08427fa917d596c4216599731f60' 'frontend-template 3f884bc95dffb9db005b9c130d710848f37e30ed'; do
      read -r dir expected <<< "$item"
      [ "$(git -C "$dir" rev-parse HEAD)" = "$expected" ] || fail "$dir pin differs; inspect before updating submodules"
    done
    need rustup; need cargo; need node; need yarn
    [[ "$(yarn --version)" == 1.* ]] || fail 'Use Yarn Classic 1'
    bash scripts/check-node.sh
    [[ "$(cd project-template && rustc --version)" == "rustc 1.100.1 "* ]] || fail 'Expected project host Rust 1.100.1'
    for file in contracts/counter-account/counter_account.masm contracts/increment-note/increment_note.masm integration/src/bin/assemble.rs; do
      [ -f "project-template/$file" ] || fail "Missing $file. This journey requires the MASM counter sources."
    done
    printf '%s\n' 'Source pins/prerequisites checked. Builds, local node and browser are separate gates.'
    ;;
  contracts)
    run_integration test -p integration --release --locked
    ;;
  frontend)
    need node; need yarn
    bash scripts/check-node.sh
    [ -d frontend-template/node_modules ] || fail 'Install locked dependencies first'
    (cd frontend-template && yarn test && yarn build)
    ;;
  artifacts)
    for name in counter-account increment-note; do
      source_path="project-template/contracts/target/$name.masp"
      [ -s "$source_path" ] || fail "Missing $source_path; run contracts first"
    done
    for name in counter-account increment-note; do
      cp "project-template/contracts/target/$name.masp" "frontend-template/public/packages/$name.masp"
    done
    printf '%s\n' 'Packages copied. Review submodule changes; configure your deployed counter ID.'
    ;;
  local)
    [ "${MIDEN_ALLOW_LOCAL:-}" = 1 ] || fail 'Explicitly set MIDEN_ALLOW_LOCAL=1; starts disposable Docker node and local client state'
    python3 scripts/local_node.py
    ;;
  testnet)
    [ "${MIDEN_ALLOW_TESTNET:-}" = 1 ] || fail 'Explicitly set MIDEN_ALLOW_TESTNET=1; this creates accounts, keys, store and submits testnet transactions'
    run_integration run --bin increment_count --release --locked -- --testnet
    ;;
  *) fail 'Usage: bash scripts/journey.sh doctor|contracts|frontend|artifacts|local|testnet' ;;
esac
