#!/usr/bin/env bash
# Shared helpers for httpget. Sourced by bin/httpget and tests.

die() {
  printf 'httpget: %s\n' "$*" >&2
  exit 2
}

require_file() {
  if [ ! -f "$1" ]; then
    die "missing file: $1"
  fi
}

config_get() {
  local config="$1"
  local preset="$2"
  local key="$3"
  require_file "$config"
  awk -v section="presets.$preset" -v key="$key" '
    /^[[:space:]]*[[]/ {
      name = $0
      sub(/^[[:space:]]*[[]/, "", name)
      sub(/[]][[:space:]]*$/, "", name)
      in_section = (name == section)
      next
    }
    in_section && $1 == key {
      value = $0
      sub(/^[^=]*=[[:space:]]*/, "", value)
      sub(/[[:space:]]*#.*$/, "", value)
      gsub(/^"|"$/, "", value)
      print value
      exit
    }
  ' "$config"
}

list_presets() {
  local config="$1"
  require_file "$config"
  awk '
    /^[[:space:]]*[[]presets[.]/ {
      name = $0
      sub(/^[[:space:]]*[[]presets[.]/, "", name)
      sub(/[]][[:space:]]*$/, "", name)
      print name
    }
  ' "$config" | sort
}

is_uint() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
    *) return 0 ;;
  esac
}
