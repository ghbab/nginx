#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "请以 root 运行"
  exit 1
fi

echo "== 停止并禁用服务"
systemctl stop nginx >/dev/null 2>&1 || true
systemctl disable nginx >/dev/null 2>&1 || true

echo "== 删除服务与二进制"
rm -f /etc/systemd/system/nginx.service
systemctl daemon-reload
rm -f /usr/sbin/nginx /run/nginx.pid

if [ "${1:-}" = "--purge" ]; then
  echo "== 清除配置、日志、缓存与用户"
  rm -rf /etc/nginx /var/log/nginx /var/cache/nginx
  userdel nginx >/dev/null 2>&1 || true
  echo "已彻底卸载"
else
  echo "已卸载程序，保留 /etc/nginx、/var/log/nginx、/var/cache/nginx"
  echo "如需彻底清除：./uninstall.sh --purge"
fi
