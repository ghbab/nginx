#!/usr/bin/env bash
set -euo pipefail

ARCH="${1:?usage: package.sh <arch>}"
V="${NGINX_VERSION:?}"

NAME="nginx-${V}-${ARCH}"
DIST="dist/${NAME}"

rm -rf "$DIST"
mkdir -p "$DIST"
cp -a stage/. "$DIST"/

cp packaging/nginx.conf     "$DIST/etc/nginx/nginx.conf"
mkdir -p "$DIST/etc/nginx/conf.d"
cp packaging/default.conf   "$DIST/etc/nginx/conf.d/default.conf"
mkdir -p "$DIST/etc/systemd/system"
cp packaging/nginx.service  "$DIST/etc/systemd/system/nginx.service"
cp packaging/install.sh     "$DIST/install.sh"
cp packaging/uninstall.sh   "$DIST/uninstall.sh"
chmod +x "$DIST/install.sh" "$DIST/uninstall.sh"

if [ -f "build/nginx-${V}/LICENSE" ]; then
  cp "build/nginx-${V}/LICENSE" "$DIST/LICENSE"
fi

cat > "$DIST/BUILD-INFO" <<EOF
version=${V}
arch=${ARCH}
built_at=$(date -u +%FT%TZ)
commit=${GITHUB_SHA:-local}
run=${GITHUB_SERVER_URL:-}/${GITHUB_REPOSITORY:-}/${GITHUB_RUN_ID:-}
glibc_baseline=2.17
openssl=${OPENSSL_VERSION:-unknown}
pcre2=${PCRE2_VERSION:-unknown}
zlib=${ZLIB_VERSION:-unknown}
EOF

tar -C dist -czf "dist/${NAME}.tar.gz" "$NAME"
ls -lh "dist/${NAME}.tar.gz"
