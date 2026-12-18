# 02 · Filtrado de tráfico con UFW

## Objetivo

Limitar el acceso SSH a los clientes autorizados y permitir el tráfico web hacia `192.168.233.140`.

## Configuración

En Ubuntu Server configuré una política de denegación de entrada y permiso de salida. Antes de activar UFW añadí la excepción para el cliente de administración de esta fase.

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow from 192.168.233.136 to any port 22 proto tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
```

Al repetir la práctica por SSH hay que sustituir la IP por la del cliente actual y mantener acceso a la consola de la máquina virtual antes de ejecutar `sudo ufw enable`.

## Validación y evidencias

Consulté `sudo ufw status verbose` y comparé el resultado con las reglas iniciales.

| Puerto TCP | Origen inicial | Origen en la captura |
| --- | --- | --- |
| 22 · SSH | `192.168.233.136` | `192.168.233.136` y `192.168.233.1` |
| 80 · HTTP | Cualquiera | Cualquiera en IPv4 e IPv6 |
| 443 · HTTPS | Cualquiera | Cualquiera en IPv4 e IPv6 |

![UFW activo con dos orígenes SSH y los puertos web abiertos en IPv4 e IPv6](../assets/imagen21.png)

## Resultado y límites

Las notas recogen una conexión SSH y una petición web correctas desde `.136`. La captura muestra las reglas activas. Para acreditar el descarte desde un tercer origen haría falta registrar esa prueba.

En la fase de Wazuh, `.136` identifica a Kali y `.1` a Windows. Conviene revisar la lista de acceso al cambiar de cliente. El [hito 04](04-fail2ban.md) muestra cómo un rechazo temporal puede preceder a una regla de permiso.

---

Anterior · [SSH](../docs/01-linux-hardening.md) | [Índice del laboratorio](../README.md) | Siguiente · [Nginx](../docs/03-nginx-https.md)
