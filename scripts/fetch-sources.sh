#!/usr/bin/env bash
set -euo pipefail

V="${NGINX_VERSION:?NGINX_VERSION is required}"
PCRE2="${PCRE2_VERSION:?}"
ZLIB="${ZLIB_VERSION:?}"
OPENSSL="${OPENSSL_VERSION:?}"

mkdir -p src
cd src

echo "== downloading nginx $V"
curl -fsSL --retry 3 --retry-delay 5 -o "nginx-$V.tar.gz"     "https://nginx.org/download/nginx-$V.tar.gz"
curl -fsSL --retry 3 --retry-delay 5 -o "nginx-$V.tar.gz.asc" "https://nginx.org/download/nginx-$V.tar.gz.asc"

echo "== verifying nginx signature"
export GNUPGHOME="$(mktemp -d)"
curl -fsSL --retry 3 https://nginx.org/keys/nginx_signing.key | gpg --batch --quiet --import

FP="$(gpg --batch --with-colons --fingerprint 2>/dev/null | awk -F: '/^fpr:/{print $10; exit}')"
EXPECTED="573BFD6B3D8FBC641079A6ABABF5BD827BD9BF62"
if [ "$FP" != "$EXPECTED" ]; then
  echo "ERROR: unexpected nginx signing key fingerprint: $FP"
  echo "如果 nginx 已轮换密钥，请核对官网后更新本脚本允许列表"
  exit 1
fi

gpg --batch --verify "nginx-$V.tar.gz.asc" "nginx-$V.tar.gz"

echo "== downloading dependencies"
curl -fsSL --retry 3 --retry-delay 5 -o "pcre2-$PCRE2.tar.gz" \
  "https://github.com/PCRE2Project/pcre2/releases/download/pcre2-$PCRE2/pcre2-$PCRE2.tar.gz"
curl -fsSL --retry 3 --retry-delay 5 -o "zlib-$ZLIB.tar.gz" \
  "https://zlib.net/fossils/zlib-$ZLIB.tar.gz"
curl -fsSL --retry 3 --retry-delay 5 -o "openssl-$OPENSSL.tar.gz" \
  "https://github.com/openssl/openssl/releases/download/openssl-$OPENSSL/openssl-$OPENSSL.tar.gz"

sha256sum nginx-*.tar.gz pcre2-*.tar.gz zlib-*.tar.gz openssl-*.tar.gz | tee SOURCES.sha256
ls -lh
