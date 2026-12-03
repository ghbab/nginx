#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:?usage: build.sh <image> <arch>}"
ARCH="${2:?}"
V="${NGINX_VERSION:?}"

echo "building nginx $V for $ARCH in $IMAGE"
docker run --rm \
  -v "$PWD:/work" \
  -w /work \
  -e NGINX_VERSION="$V" \
  -e TARGET_ARCH="$ARCH" \
  "$IMAGE" \
  bash /work/scripts/inside-container.sh
