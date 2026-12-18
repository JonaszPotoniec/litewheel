#!/usr/bin/env bash
set -euo pipefail

SCRIPT="$(dirname "$0")/release_version.sh"

assert_eq() {
  local label="$1" got="$2" want="$3"
  if [ "$got" != "$want" ]; then
    echo "FAIL [$label]: got '$got', want '$want'" >&2
    exit 1
  fi
}

run_case() {
  local out
  out=$(env "$@" bash "$SCRIPT")
  echo "$out"
}

get_field() {
  local key="$1"
  grep "^${key}=" | head -1 | cut -d= -f2-
}

# 1. First stable build of the day
out=$(run_case DATE=20261218 EXISTING_TAGS="")
assert_eq "first stable tag" "$(printf '%s\n' "$out" | get_field tag_name)" "20261218"
assert_eq "first stable release_name" "$(printf '%s\n' "$out" | get_field release_name)" "20261218"
assert_eq "first stable so_name" "$(printf '%s\n' "$out" | get_field so_name)" "litewheel-20261218-armeabi-v7a.so"
assert_eq "first stable channel" "$(printf '%s\n' "$out" | get_field channel)" "stable"

# 2. Second build same day
out=$(run_case DATE=20261218 EXISTING_TAGS="20261218")
assert_eq "second stable tag" "$(printf '%s\n' "$out" | get_field tag_name)" "20261218-v2"
assert_eq "second stable release_name" "$(printf '%s\n' "$out" | get_field release_name)" "20261218 (v2)"

# 3. Shared counter across beta and stable
out=$(run_case DATE=20261218 EXISTING_TAGS="20261218 20261218-beta.2" INPUT_CHANNEL=stable)
assert_eq "shared counter stable" "$(printf '%s\n' "$out" | get_field tag_name)" "20261218-v3"

out=$(run_case DATE=20261218 EXISTING_TAGS="20261218 20261218-v2" INPUT_CHANNEL=beta)
assert_eq "shared counter beta" "$(printf '%s\n' "$out" | get_field tag_name)" "20261218-beta.3"
assert_eq "beta release_name" "$(printf '%s\n' "$out" | get_field release_name)" "20261218 (beta 3)"

# 4. First beta build of the day
out=$(run_case DATE=20261218 EXISTING_TAGS="" INPUT_CHANNEL=beta)
assert_eq "first beta tag" "$(printf '%s\n' "$out" | get_field tag_name)" "20261218-beta"
assert_eq "first beta release_name" "$(printf '%s\n' "$out" | get_field release_name)" "20261218 (beta)"

# 5. Explicit tag
out=$(run_case DATE=20261218 EXISTING_TAGS="" INPUT_TAG=20261218-v9 INPUT_CHANNEL=stable)
assert_eq "explicit tag" "$(printf '%s\n' "$out" | get_field tag_name)" "20261218-v9"

echo "All release_version tests passed."
