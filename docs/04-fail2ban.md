# 04 · Bloqueo temporal de SSH con Fail2ban

## Objetivo

Seguir un fallo de autenticación desde `auth.log` hasta la regla de rechazo en UFW y comprobar el desbloqueo.

## Configuración

La [plantilla de Fail2ban](../configs/fail2ban/jail.local.example) activa la protección `sshd` con `maxretry = 3`, una ventana de 10 minutos y un bloqueo de 10 minutos mediante UFW.

> **Excepción importante.** La plantilla incluye `192.168.233.136` en `ignoreip`. Las capturas muestran esa IP bloqueada. Para reproducir la prueba se necesita un cliente autorizado en UFW que quede fuera de las excepciones de Fail2ban y una vía de administración independiente.

## Validación y evidencias

```bash
sudo fail2ban-client get sshd ignoreip
sudo fail2ban-client status sshd
sudo ufw status numbered
```

El registro recoge intentos con un usuario inexistente desde `192.168.233.136`. Fail2ban muestra esa dirección en la lista de bloqueos y UFW sitúa la regla `REJECT` antes del permiso de SSH.

![Estado de sshd y regla REJECT para 192.168.233.136 antes del permiso del puerto 22](../assets/imagen23.png)

<details>
<summary>Secuencia de la prueba inicial</summary>

![El cliente pasa de un rechazo de autenticación a una conexión rechazada](../assets/imagen14.png)

![Entradas de auth.log para un usuario inexistente desde 192.168.233.136](../assets/imagen15.png)

![Fail2ban registra siete fallos acumulados y una IP bloqueada](../assets/imagen16.png)

![UFW muestra un rechazo para el origen bloqueado por encima del permiso SSH](../assets/imagen17.png)

</details>

Después del desbloqueo manual con `sudo fail2ban-client set sshd unbanip 192.168.233.136`, la lista quedó vacía.

![Estado de sshd tras el desbloqueo con cero direcciones bloqueadas](../assets/imagen18.png)

## Resultado y límites

Las capturas acreditan el bloqueo y su retirada manual. El rechazo en UFW figura con destino `Anywhere`, por lo que su alcance puede afectar a otros servicios. No se conserva la lista efectiva de excepciones de esa sesión ni una prueba de expiración automática.

---

Anterior · [Nginx](../docs/03-nginx-https.md) | [Índice del laboratorio](../README.md) | Siguiente · [Copias](../docs/05-backup-restore.md)
