# 03 · HTTPS y cabeceras de seguridad con Nginx

## Objetivo

Servir el sitio de `/var/www/homelab/html` por HTTPS y comprobar la redirección desde HTTP en `192.168.233.140`.

## Configuración

Configuré el sitio `homelab` con un certificado autofirmado. El campo SAN incluye la IP del servidor. Para confiar en el certificado, el cliente también debe verificarlo contra una copia de confianza.

```bash
sudo mkdir -p /etc/ssl/homelab

sudo openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout /etc/ssl/homelab/nginx-selfsigned.key \
  -out /etc/ssl/homelab/nginx-selfsigned.crt \
  -subj "/CN=192.168.233.140/O=Homelab Cybersecurity/C=ES" \
  -addext "subjectAltName=IP:192.168.233.140"
```

La [plantilla de Nginx](../configs/nginx/nginx-homelab.example) configura TLS 1.2 y 1.3. Usa `/etc/ssl/certs/` y `/etc/ssl/private/`. Si se emplean los archivos del ejemplo anterior hay que ajustar `ssl_certificate` y `ssl_certificate_key` a `/etc/ssl/homelab/` antes de validar el sitio.

## Validación y evidencias

```bash
sudo nginx -t
curl -I http://192.168.233.140/
curl -kI https://192.168.233.140/
```

La respuesta HTTP redirigió a HTTPS con `301`. La portada devolvió `200` con las cabeceras `X-Frame-Options: SAMEORIGIN`, `X-Content-Type-Options: nosniff` y `X-XSS-Protection: 1; mode=block`.

![Redirección 301 y respuesta HTTPS 200 del 15 de octubre](../assets/imagen22.png)

<details>
<summary>Primera comprobación desde Windows</summary>

![Respuesta HTTPS del 7 de octubre con SAMEORIGIN y nosniff](../assets/imagen13.png)

</details>

## Resultado y límites

La opción `-k` omite la validación del certificado. Para comprobar también la identidad del servidor se puede usar `curl --cacert /etc/ssl/homelab/nginx-selfsigned.crt -I https://192.168.233.140/` con una copia de confianza.

Las notas describían otra variante con `DENY`, CSP, HSTS y `always`. Las capturas muestran `SAMEORIGIN` y las [respuestas 404](../assets/imagen20.png) carecen de esas cabeceras. Queda pendiente validar la variante en respuestas de éxito y de error.

---

Anterior · [UFW](../docs/02-firewall-ufw.md) | [Índice del laboratorio](../README.md) | Siguiente · [Fail2ban](../docs/04-fail2ban.md)
