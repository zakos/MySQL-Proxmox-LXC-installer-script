#!/usr/bin/env bash
# Copyright (c) 2021-2026 tteck
# Author: tteck; Co-Author: MickLesk
# Adapted for MySQL 8.4 LTS. MIT.
source /dev/stdin <<<"$FUNCTIONS_FILE_PATH"
color
verb_ip6
catch_errors
export LANG=C.UTF-8 LC_ALL=C.UTF-8
setting_up_container
network_check
update_os
msg_info "Installing Dependencies"
$STD apt-get install -y ca-certificates curl gnupg openssl
msg_ok "Installed Dependencies"
msg_info "Configuring Oracle MySQL 8.4 LTS repository"
. /etc/os-release
case "$ID:$VERSION_CODENAME" in
 debian:trixie|debian:bookworm|ubuntu:noble) ;;
 *) msg_error "Unsupported OS: $ID $VERSION_CODENAME"; exit 1;;
esac
install -d -m 755 /etc/apt/keyrings
curl -fsSL --retry 3 https://repo.mysql.com/RPM-GPG-KEY-mysql-2025 -o /tmp/mysql-release-key
gpg --batch --yes --dearmor -o /etc/apt/keyrings/mysql.gpg /tmp/mysql-release-key
chmod 644 /etc/apt/keyrings/mysql.gpg
rm -f /tmp/mysql-release-key
cat >/etc/apt/sources.list.d/mysql.sources <<EOF
Types: deb
URIs: https://repo.mysql.com/apt/$ID/
Suites: $VERSION_CODENAME
Components: mysql-8.4-lts
Signed-By: /etc/apt/keyrings/mysql.gpg
EOF
$STD apt-get -o APT::Update::Error-Mode=any update
msg_ok "Verified MySQL repository"
msg_info "Installing MySQL 8.4 LTS"
export DEBIAN_FRONTEND=noninteractive
$STD apt-get install -y mysql-community-server mysql-community-client
systemctl enable --now mysql
mysql -NBe 'SELECT VERSION()' | grep -q '^8\.4\.' || { msg_error "MySQL 8.4 verification failed"; exit 1; }
msg_ok "Installed MySQL 8.4 LTS"
msg_info "Configuring local database access"
install -d -m 755 /etc/mysql/conf.d
printf '%s\n' '[mysqld]' 'bind-address=127.0.0.1' 'mysqlx-bind-address=127.0.0.1' >/etc/mysql/conf.d/99-local.cnf
systemctl restart mysql
mysqladmin ping
mysql -NBe 'SELECT 1' | grep -qx 1
msg_ok "MySQL service verified"
motd_ssh
customize
cleanup_lxc
