#!/usr/bin/env bash
set -euo pipefail

V="${NGINX_VERSION:?}"
ARCH="${TARGET_ARCH:?}"

# 启用较新的 devtoolset（manylinux2014 镜像内提供）
# devtoolset 的 enable 脚本会引用未定义的 MANPATH，需临时关闭 nounset
shopt -s nullglob
for e in /opt/rh/devtoolset-*/enable; do
  set +u
  # shellcheck disable=SC1090
  source "$e"
  set -u
  break
done

echo "== compiler: $(gcc --version | head -n1)"
GCC_MAJOR="$(gcc -dumpversion | cut -d. -f1)"
if [ "$GCC_MAJOR" -lt 8 ]; then
  echo "ERROR: gcc >= 8 is required to build OpenSSL 3.5, got $GCC_MAJOR"
  exit 1
fi

# OpenSSL 3.5 的 Configure 依赖 Perl 的 IPC::Cmd，CentOS 7 基础 perl 未自带
if ! perl -MIPC::Cmd -e '1' >/dev/null 2>&1; then
  echo "== installing perl-IPC-Cmd"
  yum install -y perl-IPC-Cmd
fi

cd /work
rm -rf build stage
mkdir -p build stage
cd build

tar xf "../src/nginx-$V.tar.gz"
tar xf ../src/pcre2-*.tar.gz
tar xf ../src/zlib-*.tar.gz
tar xf ../src/openssl-*.tar.gz

# 依赖源码位于 build 目录下，相对 nginx 源码目录需使用 ../ 前缀
PCRE_DIR="../$(ls -d pcre2-* | head -n1)"
ZLIB_DIR="../$(ls -d zlib-*  | head -n1)"
SSL_DIR="../$(ls -d openssl-* | head -n1)"

cd "nginx-$V"

ARGS=(
  --prefix=/etc/nginx
  --sbin-path=/usr/sbin/nginx
  --modules-path=/usr/lib/nginx/modules
  --conf-path=/etc/nginx/nginx.conf
  --error-log-path=/var/log/nginx/error.log
  --http-log-path=/var/log/nginx/access.log
  --pid-path=/run/nginx.pid
  --lock-path=/run/nginx.lock
  --http-client-body-temp-path=/var/cache/nginx/client_temp
  --http-proxy-temp-path=/var/cache/nginx/proxy_temp
  --http-fastcgi-temp-path=/var/cache/nginx/fastcgi_temp
  --http-uwsgi-temp-path=/var/cache/nginx/uwsgi_temp
  --http-scgi-temp-path=/var/cache/nginx/scgi_temp
  --user=nginx
  --group=nginx
  --with-threads
  --with-file-aio
  --with-compat
  --with-pcre="$PCRE_DIR"
  --with-zlib="$ZLIB_DIR"
  --with-openssl="$SSL_DIR"
  --with-openssl-opt="no-shared no-tests"
  --with-pcre-jit
  --with-cc-opt="-O2"
  --with-http_ssl_module
  --with-http_v2_module
  --with-http_addition_module
  --with-http_auth_request_module
  --with-http_dav_module
  --with-http_flv_module
  --with-http_gunzip_module
  --with-http_gzip_static_module
  --with-http_mp4_module
  --with-http_random_index_module
  --with-http_realip_module
  --with-http_secure_link_module
  --with-http_slice_module
  --with-http_stub_status_module
  --with-http_sub_module
  --with-mail
  --with-mail_ssl_module
  --with-stream
  --with-stream_ssl_module
  --with-stream_realip_module
  --with-stream_ssl_preread_module
)

echo "== configure (http_v3 enabled)"
if ! ./configure "${ARGS[@]}" --with-http_v3_module; then
  echo "WARNING: http_v3 configure failed, retrying without it"
  ./configure "${ARGS[@]}"
fi

echo "== make"
make -j"$(nproc)"

echo "== install to staging"
make install DESTDIR=/work/stage

strip /work/stage/usr/sbin/nginx || true

echo "== binary info"
file /work/stage/usr/sbin/nginx

MAXGLIBC="$(objdump -T /work/stage/usr/sbin/nginx \
  | grep -oE 'GLIBC_[0-9]+\.[0-9]+' | sort -uV | tail -n1 || true)"
echo "max glibc symbol: ${MAXGLIBC:-none}"
if [ "${MAXGLIBC:-}" != "GLIBC_2.17" ]; then
  echo "ERROR: expected GLIBC_2.17 baseline, got ${MAXGLIBC:-unknown}"
  exit 1
fi

echo "== dynamic dependencies"
ldd /work/stage/usr/sbin/nginx || true
