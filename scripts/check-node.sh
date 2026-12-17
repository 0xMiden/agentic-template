#!/usr/bin/env bash
# Supported LTS lines. Node 26 exposes unavailable localStorage to the locked Vitest suite.
set -euo pipefail
version="$(node --version)"
IFS=. read -r major minor _ <<< "${version#v}"
if ! (( (major == 20 && minor >= 19) || (major == 22 && minor >= 12) || major == 24 )); then
  echo "Unsupported Node.js $version. Use Node 24, 22.12+ on 22.x, or 20.19+ on 20.x." >&2
  exit 1
fi
