#!/usr/bin/env bash
# Explicit stages; never submit network transactions or start services implicitly.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
fail() { printf '%s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null || fail "Missing $1; see docs/agent-first-v019.md"; }
run_integration() {
  need cargo; need midenup; need miden
  cd project-template/integration
  # The integration helper selects managed builds when MIDENUP_HOME is set.
  MIDENUP_HOME="$(midenup show home)"
  export MIDENUP_HOME
  cargo "$@"
}
case "${1:-doctor}" in
  doctor)
    need git
    for item in 'project-template 190fbd12cfc0ef199362e23924274d1146909f1a' 'frontend-template ea5778e7b3593096d3e4c9e10571211d025287bd'; do
      read -r dir expected <<< "$item"
      [ "$(git -C "$dir" rev-parse HEAD)" = "$expected" ] || fail "$dir pin differs; inspect before updating submodules"
    done
    need rustup; need cargo; need midenup; need miden; need node; need yarn
    [[ "$(yarn --version)" == 1.* ]] || fail 'Use Yarn Classic 1'
    bash scripts/check-node.sh
    [ "$(cd project-template && midenup show active-toolchain)" = 0.17.0 ] || fail 'Expected contract channel 0.17.0. Check MIDENUP_TOOLCHAIN.'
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
      source_path="project-template/contracts/$name/target/miden/release/out.masp"
      [ -s "$source_path" ] || fail "Missing $source_path; run contracts first"
    done
    for name in counter-account increment-note; do
      cp "project-template/contracts/$name/target/miden/release/out.masp" "frontend-template/public/packages/$name.masp"
    done
    printf '%s\n' 'Packages copied. Review submodule changes; configure your deployed counter ID.'
    ;;
  local)
    [ "${MIDEN_ALLOW_LOCAL:-}" = 1 ] || fail 'Explicitly set MIDEN_ALLOW_LOCAL=1; starts disposable Docker node and local client state'
    python3 scripts/local_node.py
    ;;
  testnet)
    [ "${MIDEN_ALLOW_TESTNET:-}" = 1 ] || fail 'Explicitly set MIDEN_ALLOW_TESTNET=1; this creates accounts, keys, store and submits testnet transactions'
    run_integration run --bin increment_count --release --locked
    ;;
  *) fail 'Usage: bash scripts/journey.sh doctor|contracts|frontend|artifacts|local|testnet' ;;
esac
