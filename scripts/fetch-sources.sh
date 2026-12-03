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
# nginx 发布包也可能由官方维护者（Sergey Kandaurov）个人密钥签名
curl -fsSL --retry 3 https://nginx.org/keys/pluknet.key | gpg --batch --quiet --import

# nginx 官方签名密钥允许列表（包签名密钥与维护者个人密钥）
ALLOWED="573BFD6B3D8FBC641079A6ABABF5BD827BD9BF62
8540A6F18833A80E9C1653A42FD21310B49F6B46
9E9BE90EACBCDE69FE9B204CBCDCD8A38D88A2B3
D6786CE303D9A9022998DC6CC8464D549AF75C0A"

# 逐个校验导入的每个主密钥指纹都必须在允许列表内（跳过子密钥指纹）
for FP in $(gpg --batch --with-colons --fingerprint 2>/dev/null \
  | awk -F: '$1 == "pub" { ismain = 1; next } $1 == "fpr" && ismain { print $10; ismain = 0 }'); do
  if ! printf '%s\n' "$ALLOWED" | grep -qx "$FP"; then
    echo "ERROR: unexpected nginx signing key fingerprint: $FP"
    echo "如果 nginx 已轮换密钥，请核对官网后更新本脚本允许列表"
    exit 1
  fi
done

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
