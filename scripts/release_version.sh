#!/usr/bin/env bash
# Works out the tag, release name, asset names, and channel of a litewheel release.
# Follows Classy's date-based naming scheme:
#   first build of a day:   20261218 (stable)     20261218-beta (beta)
#   later builds that day:  20261218-vN (stable)  20261218-beta.N (beta)
# N comes from one counter shared by both channels: a plain date tag or DATE-beta counts as 1,
# -vN, -build.N and -beta.N count as N, and the next build takes the highest + 1.
#
# Input only through the environment:
#   INPUT_TAG      optional workflow_dispatch tag_name input
#   INPUT_CHANNEL  optional workflow_dispatch channel input: stable, beta, or empty (defaults to stable)
#   DATE           optional YYYYMMDD override of today's UTC date (tests)
#   EXISTING_TAGS  optional list of existing tags, separated by spaces or newlines (tests)
set -euo pipefail

fail() {
  echo "::error::$*" >&2
  exit 1
}

case "${INPUT_CHANNEL:-}" in
  "" | beta | stable) ;;
  *) fail "Unknown channel '${INPUT_CHANNEL}': use beta or stable" ;;
esac

channel_of_tag() {
  if [[ "$1" =~ -beta(\.[0-9]+)?$ ]]; then echo beta; else echo stable; fi
}

release_name_of_tag() {
  local tag="$1"
  if [[ "$tag" =~ ^([0-9]{8})$ ]]; then
    echo "${BASH_REMATCH[1]}"
  elif [[ "$tag" =~ ^([0-9]{8})-v([0-9]+)$ ]]; then
    echo "${BASH_REMATCH[1]} (v${BASH_REMATCH[2]})"
  elif [[ "$tag" =~ ^([0-9]{8})-beta$ ]]; then
    echo "${BASH_REMATCH[1]} (beta)"
  elif [[ "$tag" =~ ^([0-9]{8})-beta\.([0-9]+)$ ]]; then
    echo "${BASH_REMATCH[1]} (beta ${BASH_REMATCH[2]})"
  else
    echo "$tag"
  fi
}

existing_tags() {
  if [ -n "${EXISTING_TAGS+set}" ]; then
    echo "$EXISTING_TAGS"
  else
    git fetch --tags origin >&2 || true
    git tag -l "$1"
  fi
}

check_tag_chars() {
  [[ "$1" =~ ^[A-Za-z0-9._+-]+$ ]] || fail "Tag '$1' has characters other than letters, digits, '.', '_', '+' and '-'"
}

if [ -n "${INPUT_TAG:-}" ]; then
  check_tag_chars "$INPUT_TAG"
  TAG_NAME="$INPUT_TAG"
  CHANNEL=$(channel_of_tag "$TAG_NAME")
  if [ -n "${INPUT_CHANNEL:-}" ] && [ "$INPUT_CHANNEL" != "$CHANNEL" ]; then
    fail "Tag '$TAG_NAME' is a $CHANNEL tag, but the channel is '$INPUT_CHANNEL'. Beta tags end in -beta or -beta.N."
  fi
else
  CHANNEL="${INPUT_CHANNEL:-stable}"
  DAY="${DATE:-$(date -u +'%Y%m%d')}"
  [[ "$DAY" =~ ^[0-9]{8}$ ]] || fail "DATE '$DAY' is not YYYYMMDD"

  TAGS=$(existing_tags "${DAY}*")

  HIGHEST=0
  for tag in $TAGS; do
    n=""
    if [[ "$tag" =~ ^${DAY}(-beta)?$ ]]; then
      n=1
    elif [[ "$tag" =~ ^${DAY}-(v|build\.|beta\.)([0-9]+)$ ]]; then
      n=$((10#${BASH_REMATCH[2]}))
    fi
    if [ -n "$n" ] && [ "$n" -gt "$HIGHEST" ]; then
      HIGHEST="$n"
    fi
  done

  if [ "$HIGHEST" -eq 0 ]; then
    SUFFIX=""
    [ "$CHANNEL" = beta ] && SUFFIX="-beta"
  else
    REV=$((HIGHEST + 1))
    [ "$REV" -le 99 ] || fail "More than 99 builds on $DAY"
    if [ "$CHANNEL" = beta ]; then SUFFIX="-beta.${REV}"; else SUFFIX="-v${REV}"; fi
  fi
  TAG_NAME="${DAY}${SUFFIX}"
fi

echo "tag_name=${TAG_NAME}"
echo "release_name=$(release_name_of_tag "$TAG_NAME")"
echo "so_name=litewheel-${TAG_NAME}-armeabi-v7a.so"
echo "bench_name=litewheel-bench-${TAG_NAME}-armeabi-v7a"
echo "channel=${CHANNEL}"
