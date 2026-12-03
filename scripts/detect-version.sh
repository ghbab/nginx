#!/usr/bin/env bash
set -euo pipefail

: "${GITHUB_OUTPUT:=/dev/null}"
FORCE="${FORCE:-false}"

HTML="$(curl -fsSL --retry 3 --retry-delay 5 https://nginx.org/en/download.html)"
VERSIONS="$(printf '%s' "$HTML" \
  | grep -oE 'nginx-1\.[0-9]+\.[0-9]+' \
  | sed 's/^nginx-//' \
  | sort -uV)"

STABLE="$(printf '%s\n' "$VERSIONS" | awk -F. '$2 % 2 == 0' | tail -n1)"

if [ -z "${STABLE:-}" ]; then
  echo "ERROR: failed to detect nginx stable version"
  exit 1
fi

PREV="$(cat version.txt 2>/dev/null || true)"

if [ "$FORCE" = "true" ] || [ "$PREV" != "$STABLE" ]; then
  CHANGED=true
else
  CHANGED=false
fi

echo "stable=$STABLE prev=${PREV:-none} changed=$CHANGED"
{
  echo "version=$STABLE"
  echo "changed=$CHANGED"
} >> "$GITHUB_OUTPUT"
