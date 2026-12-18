#!/bin/bash
set -euo pipefail
umask 077

backup_dir=/var/backups/homelab
log_file=/var/log/homelab_backup.log
sources=(etc/ssh/sshd_config etc/nginx/sites-available etc/fail2ban/jail.local var/www/homelab)

log() {
    printf '[%s] %s\n' "$(date -Is)" "$*" >> "$log_file"
}

tmp=''
cleanup() {
    local rc=$?
    if [[ -n "$tmp" ]]; then rm -f -- "$tmp"; fi
    if (( rc != 0 )); then log "ERROR en la fase de $stage (código $rc)"; fi
}
stage=preparación
trap cleanup EXIT
trap 'exit 1' INT TERM HUP
exec 2>> "$log_file"
mkdir -p "$backup_dir"
log "Inicio de la copia"

stage=compresión
tmp=$(mktemp "$backup_dir/.partial.XXXXXXXX")
tar -czf "$tmp" -C / "${sources[@]}"

stage=verificación
tar -tzf "$tmp" > /dev/null
archive="$backup_dir/homelab_backup_$(date +%Y-%m-%d_%H%M%S_%N).tar.gz"
mv -- "$tmp" "$archive"
tmp=''
log "Copia creada en $archive"

stage=rotación
find "$backup_dir" -maxdepth 1 -type f -name 'homelab_backup_*.tar.gz' \
    -mmin +10079 -delete
log "Rotación completada (7 días)"
