# Informe de incidente · Exposición de archivos de despliegue

**Ejercicio controlado · Octubre de 2026 · Cerrado · Impacto estimado bajo**

Dejé deliberadamente dos archivos en el directorio público de Nginx para comprobar la cobertura de Wazuh. El SIEM detectó el reconocimiento. Los registros de Nginx permitieron identificar las descargas desde Kali. Tras retirar los archivos, ambas rutas devolvieron HTTP 404.

## Alcance

| Rol | Host | IP |
|---|---|---|
| Objetivo | Ubuntu Server 22.04.5 LTS (nginx, agente Wazuh 001) | 192.168.233.140 |
| SIEM | Wazuh Manager | 192.168.233.141 |
| Origen de las pruebas | Kali Linux | 192.168.233.136 |

La primera respuesta 200 conservada corresponde al 8 de octubre a las 12:54 UTC. La última comprobación satisfactoria de `web.zip` fue una solicitud `HEAD` del 15 de octubre a las 19:57:52. Entre ambas observaciones transcurrieron algo más de siete días y siete horas. Los registros no permiten asegurar la disponibilidad continua ni fechar el inicio exacto.

## Cronología en UTC

| Fecha y hora | Evento | Fuente |
|---|---|---|
| 08-oct 12:10:31 | Sondeo a `/bmp/README.txt` desde 192.168.233.136 (301, redirección HTTP→HTTPS) | nginx |
| 08-oct 12:54:31-32 | Gobuster obtiene `README.txt` (200) y `web.zip` (200) | nginx |
| 08-oct 12:59-13:13 | Peticiones manuales con curl, 5 GET de `web.zip`, 5 de `README.txt`, 2 HEAD | nginx |
| 15-oct 19:56:35 | Escaneo Nmap (NSE). Primera alerta 31151 de la sesión | Wazuh |
| 15-oct 19:57:32-36 | Gobuster: `README.txt` (200) y `web.zip` (200) | nginx |
| 15-oct 19:57:52 | `HEAD /web.zip` devuelve 200 (última comprobación con éxito, sin transferencia del cuerpo) | nginx |
| **15-oct 20:18:58** | Retirada de ambos archivos en `/var/www/homelab/html` | journal (sudo) |
| 15-oct 20:19:53 / 20:20:07 | `HEAD /web.zip` y `HEAD /README.txt` devuelven 404 | nginx |
| 15-oct 20:20:43-47 | Re-escaneo con Gobuster: ambos archivos devuelven 404 | nginx |
| 15-oct 22:34 | `curl -skI` desde Kali: 404 en ambos | Kali |

El 15 de octubre transcurrieron 22 min 23 s desde la primera alerta (19:56:35) hasta la erradicación (20:18:58) y 55 s desde el borrado hasta el primer 404 verificado. Al ser un ejercicio lanzado por el propio analista, no representan un tiempo de respuesta real.

## Detección

La [alerta de la regla 31151](../assets/imagen26.png) corresponde a errores web repetidos desde la misma IP. El evento incluye `frequency = 14`, nivel 10 y la técnica MITRE ATT&CK `T1595.002`. El 8 de octubre se contabilizaron 387 activaciones. Durante las ráfagas se observaron intervalos de 40 a 50 ms entre alertas.

La búsqueda histórica de `"id":"200","url":"/web.zip"` no devolvió coincidencias. Esa búsqueda depende del formato y del orden de los campos. Tampoco cubre por sí sola `README.txt`.

El 15 de octubre, las reglas `202` y `203` avisaron de la saturación de la cola del agente alrededor de las 19:57 y las 20:20. Por eso utilicé el registro de acceso de Nginx para reconstruir las solicitudes.

## Análisis e impacto

- **Contenido de `web.zip`:** 11 entradas (102 035 B descomprimido) con los archivos fuente del sitio estático: `index.html`, `aviso-legal.html`, `cookies.html`, `privacidad.html`, `css/styles.css`, `js/main.js` y un favicon. Sin configuración de servidor ni scripts de backend.
- **Secretos:** búsqueda de `key|token|secret|pass|api` en `js/main.js`. Solo falsos positivos y un enlace de contacto que el sitio ya servía públicamente. La revisión se limitó a ese fichero; el resto son HTML, CSS e imagen.
- **`README.txt`** (2 116 B): archivo informativo del proyecto que describía la estructura de carpetas del sitio, nombres de archivos e instrucciones de desarrollo con Visual Studio Code y Live Server. Las notas del hito no mencionan credenciales en él. No se conserva una copia para verificarlo.
- **Alcance del acceso:** en los logs conservados, todas las peticiones a ambos archivos proceden de 192.168.233.136 (el Kali del laboratorio). La conclusión solo cubre los logs disponibles y estos dos nombres.
- **Corroboración:** el `web.zip` descargado en Kali pesa 57 583 B, igual que el registrado en nginx, y su fecha de modificación (14:59 hora local) es coherente con el GET de las 12:59 UTC.

El impacto estimado es bajo por el contenido estático revisado y el único origen observado. La revisión de secretos se limitó al JavaScript.

## Cierre

La retirada quedó registrada en el diario de `sudo`. Las dos consultas `HEAD` devolvieron 404. La comprobación posterior dejó de mostrar ambos archivos y la portada siguió respondiendo con 200. Las notas recogen una última verificación desde Kali a las 22:34.

![Respuestas 404 para web.zip y README.txt tras la retirada y respuesta 200 de index.html](../assets/imagen20.png)

## Medidas pendientes

| # | Hallazgo | Medida propuesta | Estado |
|---|---|---|---|
| 1 | Sin alerta específica observada para el ZIP | Regla propia en `local_rules.xml` para HTTP 200 sobre extensiones sensibles, validada con `wazuh-logtest` | Propuesta |
| 2 | Cientos de alertas de nivel 10 por un único escaneo | Revisar umbrales o agregación para reducir el ruido | Propuesta |
| 3 | La cola del agente se llena durante los escaneos | Revisar `client_buffer` en el `ossec.conf` del agente y repetir la prueba | Propuesta |
| 4 | Los artefactos de despliegue pueden quedar en el webroot | Denegar extensiones sensibles en nginx y desplegar sin dejar paquetes en `/var/www` | Propuesta |

## Cómo contrastar los registros

Estas consultas requieren los registros originales del laboratorio, que no se incluyen en el repositorio. La consulta con `jq` permite revisar ambas rutas sin depender del orden de los campos. Para el 15 de octubre hay que seleccionar el archivo de alertas correspondiente a ese día.

```bash
sudo zgrep -hE ' /(web\.zip|README\.txt)([? ]|$)' /var/log/nginx/access.log*
sudo journalctl --utc _COMM=sudo --since "2026-10-15 19:57:00 UTC" --until "2026-10-15 20:20:00 UTC"
alertas=/var/ossec/logs/alerts/2026/Oct/ossec-alerts-08.json
sudo jq -c 'select(.rule.id == "31151")' "$alertas" | wc -l
sudo jq -c 'select((.data.id | tostring) == "200" and (.data.url == "/web.zip" or .data.url == "/README.txt"))' "$alertas"
```

**Conclusión.** Para evaluar la exposición fue necesario relacionar cada solicitud con su respuesta HTTP. Las alertas de reconocimiento por sí solas no permiten calcular cuántos archivos se descargaron.

---

Anterior · [Wazuh](../docs/06-wazuh-siem.md) | [Índice del laboratorio](../README.md)
