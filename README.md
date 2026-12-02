# MySQL Proxmox LXC Installer

Oracle MySQL 8.4 LTS using the upstream Community Scripts container builder.

## Installation

Run on the Proxmox host as root:

```bash
var_os='debian' bash -c "$(curl -fsSL https://raw.githubusercontent.com/zakos/MySQL-Proxmox-LXC-installer-script/main/ct/mysql.sh)"
```

Defaults: Debian 13, 2 CPU cores, 2048 MB RAM, 16 GB disk, unprivileged container. The upstream builder provides default and advanced settings, storage and network configuration, and progress reporting.

## Access and updates

Use `pct enter CTID` followed by `mysql`. Database access is local only. Use the container's `update` command for package upgrades. Back up your databases before updating.

## Status

Development version, not yet tested on a live Proxmox host. Uses the Oracle 2025 release key over HTTPS and mandatory APT signature verification. No MariaDB fallback. Remote access, phpMyAdmin and automated backups are not included in this revision. The installer depends on the live upstream Community Scripts core.

## Credits

Based on [Community Scripts](https://github.com/community-scripts/ProxmoxVE) by tteck and contributors, MIT licensed.
