#!/usr/bin/env bash
set -Eeuo pipefail
# Standalone installer inspired by Community Scripts (MIT), tteck and MickLesk.
[[ $EUID == 0 ]] && command -v pct >/dev/null || { echo 'Run on Proxmox as root'; exit 1; }
exec 3</dev/tty
ask(){ local v; read -r -u 3 -p "$1 [$2]: " v; printf '%s' "${v:-$2}"; }
id=$(pvesh get /cluster/nextid); name=mysql; cores=2; ram=2048; disk=16; bridge=vmbr0
mode=$(ask 'Mode (default/advanced)' default)
pvesm status
storage=$(ask 'Container storage' local-lvm); templates=$(ask 'Template storage' local)
if [[ $mode == advanced ]]; then
 id=$(ask 'CT ID' "$id"); name=$(ask 'Hostname' "$name"); cores=$(ask 'CPU' "$cores"); ram=$(ask 'RAM MB' "$ram"); disk=$(ask 'Disk GB' "$disk"); bridge=$(ask 'Bridge' "$bridge")
fi
for n in "$id" "$cores" "$ram" "$disk"; do [[ $n =~ ^[1-9][0-9]*$ ]] || exit 1; done
[[ $name =~ ^[a-zA-Z0-9-]+$ && $bridge =~ ^[a-zA-Z0-9_.-]+$ ]] || exit 1
pveam update
image=$(pveam available --section system | awk '$2 ~ /^ubuntu-24.04-standard_.*amd64.tar/ {print $2}' | sort -V | tail -1)
[[ -n $image ]] || { echo 'Ubuntu template not found'; exit 1; }
pveam download "$templates" "$image"
[[ $(ask "Create CT $id on $storage? (yes/no)" no) == yes ]] || exit 0
pct create "$id" "$templates:vztmpl/$image" --hostname "$name" --cores "$cores" --memory "$ram" --swap 512 --rootfs "$storage:$disk" --net0 "name=eth0,bridge=$bridge,ip=dhcp" --unprivileged 1 --onboot 1
trap 'echo "Installation failed. CT $id retained for diagnosis." >&2' ERR
pct start "$id"
for i in {1..60}; do pct exec "$id" -- getent hosts archive.ubuntu.com >/dev/null 2>&1 && break; sleep 2; done
pct exec "$id" -- bash -s <<'GUEST'
set -Eeuo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y ca-certificates curl gnupg openssl
curl -fsSL https://repo.mysql.com/RPM-GPG-KEY-mysql-2023 -o /tmp/mysql-key
fingerprint=$(gpg --batch --show-keys --with-colons /tmp/mysql-key | awk -F: '$1=="fpr" {print $10; exit}')
[[ $fingerprint == BCA43417C3B485DD128EC6D4B7B3B788A8D3785C ]] || { echo 'Unexpected MySQL signing key; review Oracle documentation'; exit 1; }
gpg --batch --dearmor -o /usr/share/keyrings/mysql-oracle.gpg /tmp/mysql-key
rm /tmp/mysql-key
printf '%s\n' 'deb [signed-by=/usr/share/keyrings/mysql-oracle.gpg] https://repo.mysql.com/apt/ubuntu/ noble mysql-8.4-lts' > /etc/apt/sources.list.d/mysql-oracle.list
apt-get update
apt-get install -y mysql-community-server
systemctl enable --now mysql
mysql -NBe 'SELECT VERSION()' | grep '^8\.4\.'
install -d -m 700 /var/backups/mysql
cat > /usr/local/sbin/mysqlctl <<'CTL'
#!/usr/bin/env bash
set -Eeuo pipefail
umask 077
case ${1:-status} in
 status) systemctl status mysql --no-pager; mysql -NBe 'SELECT VERSION()';;
 doctor) systemctl is-active mysql; mysqladmin ping; mysql -NBe 'SELECT VERSION()'; df -h /var/lib/mysql;;
 backup) f=/var/backups/mysql/all-$(date +%Y%m%d-%H%M%S).sql.gz; trap 'rm -f "$f.tmp"' EXIT; mysqldump --all-databases --single-transaction --routines --events --triggers | gzip > "$f.tmp"; mv "$f.tmp" "$f"; echo "$f";;
 restore) [[ -f ${2:-} ]] || exit 2; gzip -t -- "$2"; read -r -p 'Overwrite databases? Type RESTORE: ' answer; [[ $answer == RESTORE ]] || exit 1; gzip -dc -- "$2" | mysql;;
 update) "$0" backup; apt-get update; apt-get install --only-upgrade -y mysql-community-server mysql-community-client; "$0" doctor;;
 logs) journalctl -u mysql -n 100 --no-pager;;
 *) echo 'Usage: mysqlctl {status|doctor|backup|restore FILE|update|logs}'; exit 2;;
esac
CTL
chmod 755 /usr/local/sbin/mysqlctl
printf '%s\n' '[mysqld]' 'bind-address=127.0.0.1' 'mysqlx-bind-address=127.0.0.1' > /etc/mysql/conf.d/99-local.cnf
systemctl restart mysql
printf '%s\n' '0 3 * * * root /usr/local/sbin/mysqlctl backup && find /var/backups/mysql -name "all-*.sql.gz" -mtime +7 -delete' > /etc/cron.d/mysql-backup
mysqlctl doctor
GUEST
pct exec "$id" -- ip -4 -brief address
printf 'CT %s ready. Local access: pct enter %s; mysql\n' "$id" "$id"
