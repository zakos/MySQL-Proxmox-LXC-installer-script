# MySQL Proxmox LXC Installer

Standalone installer for Oracle MySQL 8.4 LTS on Ubuntu 24.04 in an unprivileged Proxmox LXC container. Inspired by Proxmox Community Scripts.

## Quick start

Review [install.sh](install.sh) before running the following command as root on the Proxmox host:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/zakos/MySQL-Proxmox-LXC-installer-script/main/install.sh)"
```

## Features and defaults

- Default and advanced installation modes
- Automatic container ID and selectable storage
- 2 CPU cores, 2048 MB RAM, 512 MB swap, 16 GB disk
- DHCP on vmbr0, automatic startup
- Native MySQL packages, no Docker
- Daily compressed logical backups at 03:00, pruning files older than seven days
- Local-only database access

## Management

Enter the container with `pct enter CTID` as root.

| Command | Purpose |
| --- | --- |
| mysqlctl status | Service status and version |
| mysqlctl doctor | Health and disk checks |
| mysqlctl backup | Create logical backup |
| mysqlctl restore FILE | Restore a gzip-compressed SQL backup |
| mysqlctl update | Back up and upgrade server/client packages |
| mysqlctl logs | Recent service logs |

Backups are stored in /var/backups/mysql. Keep independent off-host backups and test recovery. Restore can overwrite data and requires confirmation.

## Requirements and limitations

A Proxmox host with Internet access, working DNS, DHCP and suitable container/template storage. This is a development version. Live installation, Oracle repository signing-key validity and recovery have not been verified. LAN access and phpMyAdmin are planned, not implemented. Failed containers are retained for diagnosis. Do not disable package signature verification.

## Credits

Inspired by [Proxmox Community Scripts](https://github.com/community-scripts/ProxmoxVE), tteck and MickLesk.
