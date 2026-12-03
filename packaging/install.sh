#!/usr/bin/env bash
set -euo pipefail

BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "$(id -u)" -ne 0 ]; then
  echo "请以 root 运行"
  exit 1
fi

echo "== 停止可能存在的 nginx"
systemctl stop nginx >/dev/null 2>&1 || true

echo "== 创建 nginx 用户"
if ! id nginx >/dev/null 2>&1; then
  useradd -r -s /sbin/nologin -d /var/cache/nginx nginx
fi

echo "== 备份并安装配置"
if [ -d /etc/nginx ] && [ ! -f /etc/nginx/.ghbab-build ]; then
  BAK="/etc/nginx.bak.$(date +%Y%m%d%H%M%S)"
  cp -a /etc/nginx "$BAK"
  echo "existing config backed up to $BAK"
fi
rm -rf /etc/nginx
cp -a "$BASE/etc/nginx" /etc/nginx
touch /etc/nginx/.ghbab-build

install -d -m 0755 /var/log/nginx
install -d -m 0755 /var/cache/nginx \
  /var/cache/nginx/client_temp \
  /var/cache/nginx/proxy_temp \
  /var/cache/nginx/fastcgi_temp \
  /var/cache/nginx/uwsgi_temp \
  /var/cache/nginx/scgi_temp

echo "== 安装二进制与服务"
install -m 0755 "$BASE/usr/sbin/nginx" /usr/sbin/nginx
install -m 0644 "$BASE/etc/systemd/system/nginx.service" /etc/systemd/system/nginx.service

/usr/sbin/nginx -t

systemctl daemon-reload
systemctl enable nginx >/dev/null
systemctl restart nginx

systemctl --no-pager --full status nginx | head -n 15
echo "完成。配置文件: /etc/nginx/nginx.conf"
