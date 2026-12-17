#!/usr/bin/env bash
# Smoke tests for httpget. No network access.

set -eu

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
CONFIG="$ROOT/config/endpoints.toml"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

fail() {
  printf 'not ok - %s\n' "$*" >&2
  exit 1
}

ok() {
  printf 'ok - %s\n' "$*"
}

[ -x "$ROOT/bin/httpget" ] || fail "bin/httpget is not executable"
ok "entry point is executable"

[ -f "$CONFIG" ] || fail "missing config"
ok "config exists"

presets=$("$ROOT/bin/httpget" --list --config "$CONFIG")
printf '%s\n' "$presets" | grep -qx 'status' || fail "status preset missing"
printf '%s\n' "$presets" | grep -qx 'headers' || fail "headers preset missing"
ok "preset list includes status and headers"

dry=$("$ROOT/bin/httpget" --preset status --dry-run --config "$CONFIG")
case "$dry" in
  curl*httpbin.org*) ;;
  *) fail "dry-run does not show curl command" ;;
esac
ok "dry-run prints a curl command"

inline=$("$ROOT/bin/httpget" --url https://httpbin.org/status/204 --dry-run)
case "$inline" in
  *"preset=inline"*) ;;
  *) fail "inline dry-run missing preset label" ;;
esac
ok "inline dry-run uses inline label"

if "$ROOT/bin/httpget" --timeout nope --url https://httpbin.org/status/204 >/dev/null 2>&1; then
  fail "bad timeout accepted"
fi
ok "bad timeout rejected"

if "$ROOT/bin/httpget" --preset missing --config "$CONFIG" >/dev/null 2>&1; then
  fail "unknown preset accepted"
fi
ok "unknown preset rejected"

python3 - "$CONFIG" <<'PY'
import sys
import tomllib

with open(sys.argv[1], "rb") as handle:
    data = tomllib.load(handle)

presets = data.get("presets", {})
assert "status" in presets
assert presets["status"]["method"] == "GET"
assert presets["post"]["method"] == "POST"
PY
ok "config parses as TOML"

printf 'all tests passed\n'
