#!/usr/bin/env bash
# Copyright (c) 2021-2026 tteck
# Adapted from Community Scripts MariaDB launcher; MIT.
export COMMUNITY_SCRIPTS_URL="https://raw.githubusercontent.com/zakos/MySQL-Proxmox-LXC-installer-script/main"
_cs_boot="${COMMUNITY_SCRIPTS_CORE_DIR:-$(dirname "${BASH_SOURCE[0]}")/../../core}/core/build.func"
source "$_cs_boot" 2>/dev/null || source <(curl -fsSL "${COMMUNITY_SCRIPTS_CORE_URL:-https://raw.githubusercontent.com/community-scripts/core/main}/core/build.func")
APP="MySQL"
var_tags="${var_tags:-database}"
var_cpu="${var_cpu:-2}"
var_ram="${var_ram:-2048}"
var_disk="${var_disk:-16}"
var_unprivileged="${var_unprivileged:-1}"
var_os="${var_os:-debian}"
if [[ "$var_os" == ubuntu ]]; then
 var_version="${var_version:-24.04}"
else
 var_version="${var_version:-13}"
fi
header_info "$APP"
variables
color
catch_errors
function update_script() {
 header_info
 check_container_storage
 check_container_resources
 if ! command -v mysql >/dev/null; then
   msg_error "No MySQL installation found"
   exit 1
 fi
 msg_info "Updating MySQL LXC"
 apt_update_safe
 $STD apt -y upgrade
 systemctl is-active --quiet mysql
 msg_ok "Updated successfully!"
}
start
build_container
description
msg_ok "Completed successfully!"
echo -e "${INFO}${YW}MySQL container IP: ${IP}${CL}"
echo -e "${INFO}Local access only: pct enter ${CTID}, then mysql"
