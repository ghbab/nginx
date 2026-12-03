# nginx 预编译包（x86_64 / aarch64）

自动跟随 nginx 官方 stable 版本构建，产物为免编译 tar.gz。

## 下载

https://github.com/ghbab/nginx/releases

资产：
- `nginx-<version>-x86_64.tar.gz`
- `nginx-<version>-aarch64.tar.gz`
- `SHA256SUMS`

## 适用系统

- CentOS 7.5 / 7.6
- Ubuntu 22.04
- openEuler 22.03

glibc 基线 2.17；OpenSSL / PCRE2 / zlib 已静态编译，目标机无需安装。

## 安装

```bash
tar xzf nginx-<version>-<arch>.tar.gz
cd nginx-<version>-<arch>
sha256sum -c ../SHA256SUMS   # 若已单独下载
sudo ./install.sh
```

安装后：

```bash
systemctl status nginx
nginx -V
curl -I http://127.0.0.1/nginx-health
```

## 卸载

```bash
sudo ./uninstall.sh          # 保留配置与日志
sudo ./uninstall.sh --purge  # 彻底清除
```

## 说明

- 仅包含 nginx 官方模块，不含第三方模块。
- Windows 版不在此仓库范围。
