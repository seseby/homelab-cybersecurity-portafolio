# Informe de Incidente: Exposición controlada de artefactos de despliegue

> **Naturaleza del documento:** ejercicio controlado de detección y respuesta (Hito 06). Los archivos expuestos se dejaron en el webroot **a propósito** para validar la detección en Wazuh y el ciclo de respuesta. No se trata de un incidente real.

| Campo                | Valor                                                                              |
| -------------------- | ---------------------------------------------------------------------------------- |
| Tipo                 | Ejercicio de exposición controlada + reconocimiento web (Nmap, Gobuster)           |
| Severidad evaluada   | Informativa / baja (el contenido expuesto era el sitio estático, sin credenciales) |
| Estado               | Cerrado                                                                            |
| Técnica MITRE ATT&CK | T1595.002 (Reconnaissance, Vulnerability Scanning)                                 |
| Detección            | Wazuh, regla 31151 (nivel 10 de 15)                                                |
| Fuente de verdad     | `/var/log/nginx/access.log` (nginx)                                                |
| Zona horaria         | UTC (salvo indicación)                                                             |

## 1. Entorno

| Rol | Host | IP |
|---|---|---|
| Objetivo | Ubuntu Server 24.04 (nginx, agente Wazuh 001) | 192.168.233.140 |
| SIEM | Wazuh Manager | 192.168.233.141 |
| Origen de las pruebas | Kali Linux | 192.168.233.136 |

## 2. Resumen

Dos archivos, `web.zip` (57 583 B) y `README.txt` (2 116 B), permanecieron accesibles por HTTPS en el webroot durante **al menos 7 días y 7 horas** (de 08-oct 12:54 a 15-oct 20:18, la primera y la última observación en los logs conservados). Wazuh detectó los escaneos de reconocimiento con la regla 31151, pero **no generó ninguna alerta por las descargas exitosas (HTTP 200)** de esos archivos. Se erradicaron el 15-oct a las 20:18:58 y se verificó el cierre con cuatro comprobaciones independientes que devolvieron 404.

## 3. Cronología (UTC)

| Fecha y hora | Evento | Fuente |
|---|---|---|
| 08-oct 12:10:31 | Sondeo a `/bmp/README.txt` desde 192.168.233.136 (301, redirección HTTP→HTTPS) | nginx |
| 08-oct 12:54:31-32 | Gobuster obtiene `README.txt` (200) y `web.zip` (200) | nginx |
| 08-oct 12:59-13:13 | Descargas manuales con curl: 5 GET de `web.zip`, 5 de `README.txt`, 2 HEAD | nginx |
| 15-oct 19:56:35 | Escaneo Nmap (NSE). Primera alerta 31151 | Wazuh |
| 15-oct 19:57:32-36 | Gobuster: `README.txt` (200) y `web.zip` (200) | nginx |
| 15-oct 19:57:52 | `HEAD /web.zip` devuelve 200 (último acceso con éxito registrado) | nginx |
| **15-oct 20:18:58** | **Erradicación:** `sudo rm -f web.zip README.txt` en `/var/www/homelab/html` | journal (sudo) |
| 15-oct 20:19:53 / 20:20:07 | `HEAD /web.zip` y `HEAD /README.txt` devuelven 404 | nginx |
| 15-oct 20:20:43-47 | Re-escaneo con Gobuster: ambos archivos devuelven 404 | nginx |
| 15-oct 22:34 | `curl -skI` desde Kali: 404 en ambos | Kali |

Métricas del 15-oct: 22 min 23 s desde la primera alerta (19:56:35) hasta la erradicación (20:18:58); 55 s desde el borrado hasta el primer 404 verificado. Al ser un ejercicio lanzado por el propio analista, no representan un tiempo de respuesta real.

## 4. Detección

- **Reconocimiento detectado:** la regla 31151 (*Multiple web server 400 error codes from same source ip*, nivel 10, `frequency` 14, grupos `web_scan` y `recon`) se disparó en ambos escaneos. El 08-oct se registraron **387 alertas 31151** en `ossec-alerts-08.json`.
- **Exposición no detectada:** 0 alertas asociadas a un 200 sobre `/web.zip`, tanto el 08-oct como en `alerts.json` del 15-oct. La regla 31151 se basa en errores 4xx; una descarga exitosa no la activa.
- **Tormenta de alertas:** tras superar el umbral, cada petición 4xx adicional reevalúa la regla. En cada escaneo hubo alertas separadas por unos 40-50 ms durante unos 15 s.
- **Pérdida de eventos en el agente:** el 15-oct se registraron las reglas 202 (cola al 90 %) y 203 (cola llena, *events may be lost*) a las 19:57:33, 19:57:35, 19:57:37 y 20:20:45-47. Los recuentos de Wazuh no son un inventario completo de las peticiones; el `access.log` sí lo es.

## 5. Análisis e impacto

- **Contenido de `web.zip`:** 11 entradas (102 035 B descomprimido) con los fuentes del sitio estático: `index.html`, `aviso-legal.html`, `cookies.html`, `privacidad.html`, `css/styles.css`, `js/main.js` y un favicon. Sin configuración de servidor ni scripts de backend.
- **Secretos:** búsqueda de `key|token|secret|pass|api` en `js/main.js`; solo falsos positivos y un enlace de contacto que el sitio ya servía públicamente. La revisión se limitó a ese fichero; el resto son HTML, CSS e imagen.
- **`README.txt`** (2 116 B): archivo informativo del proyecto que describía la estructura de carpetas del sitio, nombres de archivos e instrucciones de desarrollo con Visual Studio Code y Live Server. Las notas del hito no mencionan credenciales en él. No se conserva copia del archivo; esta descripción procede de dichas notas.
- **Alcance del acceso:** en los logs conservados, todas las peticiones a ambos archivos proceden de 192.168.233.136 (el Kali del laboratorio). La conclusión solo cubre los logs disponibles y estos dos nombres.
- **Corroboración:** el `web.zip` descargado en Kali pesa 57 583 B, igual que el registrado en nginx, y su fecha de modificación (14:59 hora local) es coherente con el GET de las 12:59 UTC.

## 6. Contención, erradicación y recuperación

1. Erradicación: eliminación de ambos archivos (`rm -f`), registrada en el journal de sudo a las 20:18:58.
2. Verificación: `curl -skI` / `HEAD` a ambas URL → 404; re-escaneo con Gobuster sin hallazgos de esos archivos; comprobación final desde Kali a las 22:34.
3. Recuperación: no aplica restauración. El sitio sigue sirviendo su contenido normal.

## 7. Hallazgos y medidas

Las medidas están **propuestas**; ninguna se da por implementada hasta tener su evidencia.

| # | Hallazgo | Medida propuesta | Estado |
|---|---|---|---|
| 1 | Las descargas exitosas de archivos sensibles (`.zip`, `.bak`, `.sql`...) no generan alerta | Regla propia en `local_rules.xml` para HTTP 200 sobre extensiones sensibles, validada con `wazuh-logtest` | Propuesta |
| 2 | Cientos de alertas de nivel 10 por un único escaneo | Revisar umbrales o agregación para reducir el ruido | Propuesta |
| 3 | La cola del agente se llena durante los escaneos | Revisar `client_buffer` en el `ossec.conf` del agente y repetir la prueba | Propuesta |
| 4 | Los artefactos de despliegue pueden quedar en el webroot | Denegar extensiones sensibles en nginx y desplegar sin dejar paquetes en `/var/www` | Propuesta |

## 8. Limitaciones

- La ventana de exposición es un **mínimo observable**: los logs no permiten saber desde cuándo estaban los archivos.
- No se conserva copia de `README.txt`; su contenido se conoce solo por la descripción de las notas del hito.
- Escenario de laboratorio con un único origen y detección conocida de antemano.

## 9. Evidencias reproducibles

| Qué demuestra | Comando |
|---|---|
| Accesos a los archivos (200 y 404) | `sudo zgrep -hE "web\.zip\|README\.txt" /var/log/nginx/access.log*` |
| Hora del borrado | `sudo journalctl _COMM=sudo --since "2026-10-15 19:57:00 UTC" --until "2026-10-15 20:20:00 UTC" \| grep -E "web\.zip\|README"` |
| Alertas 31151 del 08-oct | `sudo grep -c '"id":"31151"' /var/ossec/logs/alerts/2026/Oct/ossec-alerts-08.json` |
| Ninguna alerta por el 200 | `sudo grep -c '"id":"200","url":"/web.zip"' <fichero de alertas>` (resultado 0) |
| Cierre | `curl -skI https://192.168.233.140/web.zip \| head -1` (404) |
| Contenido del zip | `unzip -l web.zip` |
