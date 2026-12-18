# 05 · Copias de seguridad y restauración

## Objetivo

Recuperar la configuración de los servicios y los archivos del sitio sin sobrescribir el servidor en uso.

## Configuración

El [script de copias](../scripts/backup-homelab.sh) guarda archivos `.tar.gz` en `/var/backups/homelab/` y registra cada ejecución en `/var/log/homelab_backup.log`.

| Componente | Ruta incluida |
| --- | --- |
| OpenSSH | `/etc/ssh/sshd_config` |
| Nginx | `/etc/nginx/sites-available` |
| Fail2ban | `/etc/fail2ban/jail.local` |
| Sitio web | `/var/www/homelab` |

En la máquina virtual programé la ejecución diaria a las 02:00 en el crontab de `root`. Para instalar la versión revisada desde la raíz del repositorio se puede usar `sudo install -m 700 scripts/backup-homelab.sh /usr/local/bin/backup-homelab.sh`.

```cron
0 2 * * * /usr/local/bin/backup-homelab.sh
```

## Validación y evidencias

Las capturas del 7 y el 15 de octubre muestran las copias generadas en el laboratorio.

![Dos copias de 12 KiB en el directorio de respaldos del 7 de octubre](../assets/imagen19.png)

![Ejecución manual y listado de tres copias de 65 KiB el 15 de octubre](../assets/imagen24.png)

En la prueba de recuperación extraje la copia del 7 de octubre en una ruta temporal y revisé los directorios de SSH y del sitio. Para repetirla, hay que elegir una copia disponible.

```bash
copia=/var/backups/homelab/homelab_backup_2026-10-07_124015.tar.gz
destino=$(sudo mktemp -d)
sudo tar -xzf "$copia" -C "$destino"
sudo ls -la "$destino/etc/ssh/" "$destino/var/www/homelab/html/"
```

## Resultado y límites

La extracción permitió revisar la estructura recuperada. Las capturas corresponden al listado de copias. No documentan una reconstrucción completa de la máquina.

La versión revisada corrige una línea truncada en el registro de rotación. Crea un archivo temporal con permisos `600`, comprueba que se puede listar y publica la copia antes de retirar archivos con siete días cumplidos. Si falla la compresión, conserva las copias anteriores.

En una prueba aislada con rutas de ejemplo se comparó el contenido extraído con los originales. Se comprobó también la rotación con copias de seis y ocho días y el fallo al retirar un archivo de origen.

**Pendiente.** Replicar las copias fuera de la máquina virtual. El respaldo local no cubre UFW, los fragmentos de SSH, las claves TLS ni la configuración de Wazuh.

---

Anterior · [Fail2ban](../docs/04-fail2ban.md) | [Índice del laboratorio](../README.md) | Siguiente · [Wazuh](../docs/06-wazuh-siem.md)
