# 01 · Acceso SSH con claves Ed25519

## Objetivo

Restringir el acceso remoto a Ubuntu Server (`192.168.233.140`) y comprobar qué ocurre cuando el cliente no presenta una clave.

## Configuración

Generé un par de claves en cada cliente autorizado (Windows y Ubuntu) con `ssh-keygen -t ed25519 -C "admin-homelab"`. Añadí solo las claves públicas a `~/.ssh/authorized_keys` de la cuenta `sebastian`. En el servidor apliqué permisos `700` al directorio y `600` al archivo.

La [plantilla de OpenSSH](../configs/ssh/sshd_config.example) incluye estos ajustes.

```text
PermitRootLogin no
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitEmptyPasswords no
```

Las notas también recogen `MaxAuthTries 3` y `AllowUsers sebastian`. La plantilla publicada no activa esas dos directivas y las capturas no permiten confirmar sus valores efectivos.

## Validación y evidencias

OpenSSH carga también los fragmentos de `/etc/ssh/sshd_config.d/`. Antes de cerrar la sesión de administración conviene validar la sintaxis, recargar el servicio y comprobar el acceso con clave en una segunda sesión.

```bash
sudo sshd -t && sudo systemctl reload ssh
sudo sshd -T | grep -Ei '^(passwordauthentication|pubkeyauthentication|permitrootlogin|kbdinteractiveauthentication|maxauthtries|allowusers) '
```

En la comprobación original consulté `PasswordAuthentication` y obtuve `no`.

![Salida de sshd -T con passwordauthentication no](../assets/imagen11.png)

Desde el cliente desactivé el uso de claves públicas para esa conexión. El servidor respondió con `Permission denied (publickey)`.

![El servidor rechaza la conexión de sebastian sin clave pública](../assets/imagen12.png)

## Resultado y límites

La prueba confirma el rechazo sin clave para esa cuenta. Para documentar también el acceso permitido faltaría una captura de inicio de sesión con la clave autorizada.

---

[Índice del laboratorio](../README.md) | Siguiente · [UFW](../docs/02-firewall-ufw.md)
