# Fase 2: Detección, Monitoreo y Threat Hunting con Wazuh SIEM

## 🎯 Objetivo
Desplegar la arquitectura de monitoreo y detección de la **Fase 2 (Blue Team / SIEM)** mediante la integración de un **agente de Wazuh** en el servidor objetivo (`Ubuntu Server`), la centralización y decodificación de registros de acceso web (`/var/log/nginx/access.log`), y la ejecución de auditorías de vulnerabilidades y simulación de ataques de reconocimiento desde **Kali Linux**. Asimismo, se valida el pipeline de ingesta de eventos e investigación de incidentes hasta el análisis forense de los registros estructurados en `/var/ossec/logs/alerts/alerts.json` en el **Wazuh Manager**.

> **Contexto del ejercicio:** los archivos `web.zip` y `README.txt` se dejaron en el webroot **a propósito** para validar la detección y la respuesta. Los hallazgos de la sección 4 describen ese ejercicio controlado, no una brecha real. El informe completo, con cronología y evidencias, está en [el informe de incidente](../incident-reports/web-exposure.md).

---

## 📐 1. Arquitectura de Monitoreo y Flujo de Ingesta

El laboratorio cuenta con un flujo completo de telemetría de seguridad compuesto por tres nodos centralizados:

```text
┌───────────────────────────────┐
│     Kali Linux (Atacante)     │
│      IP: 192.168.233.136      │
│          User: seby           │
└──────────────┬────────────────┘
               │
               │  [Nmap / Gobuster / Curl]
               ▼
┌───────────────────────────────┐         ┌───────────────────────────────┐
│   Ubuntu Target Server (001)  │         │     Wazuh Manager Server      │
│      IP: 192.168.233.140      │         │      IP: 192.168.233.141      │
├───────────────────────────────┤         ├───────────────────────────────┤
│ • Nginx Web Server (HTTPS)    │──Logs──►│ • Wazuh Manager (wazuh-server)│
│ • /var/log/nginx/access.log   │ Agent   │ • Decoder: web-accesslog      │
│ • Wazuh Agent v4.14.8-1       │ Envio   │ • Engine de Reglas y Alertas  │
└───────────────────────────────┘         │ • /var/ossec/logs/alerts/     │
                                          └───────────────────────────────┘
```

**Cadena de Ingesta y Detección:**  
`Kali Linux (192.168.233.136) → Nginx (192.168.233.140) → access.log → Wazuh Agent (001) → Wazuh Manager (wazuh-server) → Reglas & Alertas SIEM → Dashboard / Threat Hunting`


## ⚙️ 2. Despliegue del Agente de Wazuh en Ubuntu Server

Para vincular el servidor objetivo con el SIEM centralizado (`192.168.233.141`), se descargó e instaló el paquete del agente de Wazuh preconfigurando las variables de entorno para su registro automático.

### A. Instalación del Agente (.deb amd64)
```bash
# Descarga e instalación del paquete Debian del agente de Wazuh v4.14.8
wget https://.../wazuh-agent_4.14.8-1_amd64.deb

sudo WAZUH_MANAGER='192.168.233.141' \
     WAZUH_AGENT_GROUP='default' \
     WAZUH_AGENT_NAME='ubuntu-target-server' \
     dpkg -i ./wazuh-agent_4.14.8-1_amd64.deb
```

### B. Habilitación y Verificación del Servicio
```bash
sudo systemctl daemon-reload
sudo systemctl enable --now wazuh-agent
sudo systemctl status wazuh-agent
```

### C. Configuración de Monitorización de Logs Web
En el archivo de configuración del agente (`/var/ossec/etc/ossec.conf`), se aseguró la recopilación continua de los registros de Nginx:
```xml
<localfile>
  <log_format>web-accesslog</log_format>
  <location>/var/log/nginx/access.log</location>
</localfile>
```

![Descripción de la imagen](../assets/imagen27.png)

## 🔍 3. Auditoría de Seguridad y Reconocimiento desde Kali Linux

Desde la máquina atacante **Kali Linux (`192.168.233.136`)**, se ejecutó una fase de descubrimiento de servicios, escaneo de vulnerabilidades y fuzzer de contenido web sobre el servidor **`192.168.233.140`**.

### A. Reconocimiento de Red y Descubrimiento de Puertos (Nmap)
```bash
# Escaneo de todos los puertos TCP
nmap -sS -p- 192.168.233.140

# Detección de versiones y scripts por defecto en puertos activos
nmap -sV -sC -p22,80,443 192.168.233.140
```

**Resultados obtenidos:**
* **22/tcp SSH:** OpenSSH 8.9p1 Ubuntu 3ubuntu0.17
* **80/tcp HTTP:** Nginx 1.18.0 (Redirección 301 a HTTPS)
* **443/tcp HTTPS:** Nginx 1.18.0 (Certificado SSL `CN=192.168.233.140`, `Organization=Homelab`, `Country=ES`, Válido: `2026-10-07 -> 2027-10-07`; el cliente no lo valida contra una CA, por eso se usa `curl -k`)

*Nota:* el puerto 22 aparece abierto desde Kali porque, en el momento del escaneo, existía una regla temporal de UFW que permitía SSH desde la IP del Kali, creada para la prueba de Fail2ban del Hito 04.

### B. Inspección de Cabeceras HTTP/HTTPS
```bash
# Verificación de la redirección HTTP
curl -I http://192.168.233.140

# Verificación de cabeceras de seguridad en HTTPS
curl -k -I https://192.168.233.140
```

**Respuesta recibida:**
```http
HTTP/1.1 200 OK
Server: nginx
Content-Type: text/html
X-Frame-Options: SAMEORIGIN
X-Content-Type-Options: nosniff
X-XSS-Protection: 1; mode=block
```
*Nota de Auditoría:* Se identificó la ausencia de las cabeceras `HSTS` (*HTTP Strict Transport Security*) y `CSP` (*Content Security Policy*), anotadas para hardening futuro. Además, `X-XSS-Protection` está obsoleta y los navegadores modernos la ignoran, así que no debe contarse como control efectivo.

### C. Enumeración de Recursos Web y Análisis Estático
```bash
# Descarga de la página principal
curl -k https://192.168.233.140/ -o index.html

# Extracción de referencias internas y assets
grep -Eo '(src|href)="[^"]+"' index.html
```


## 💥 4. Hallazgos de Exposición de Información (Ejercicio Controlado)

Mediante el uso de **Gobuster** y scripts de enumeración en bucle, se identificaron los artefactos que se dejaron expuestos intencionadamente en el servidor web y se evaluó su impacto real.

### A. Fuzzing de Directorios con Gobuster (escaneo del 08-oct-2026)
```bash
gobuster dir -u https://192.168.233.140/ \
  -w /usr/share/wordlists/dirb/common.txt \
  -k \
  -x html,js,css,json,txt,bak,old,zip
```

**Resultados del escaneo:**
* `/assets` (301)
* `/cookies.html` (200)
* `/css` (301)
* `/index.html` (200)
* `/js` (301)
* **`/README.txt` (200 OK)**
* **`/web.zip` (200 OK)**

---

### B. Detalle de Hallazgos

#### 🟡 Hallazgo 1: Exposición de Artefactos de Despliegue (`/web.zip`) — Severidad Baja / Informativa
Se detectó un archivo comprimido expuesto directamente en la raíz web con los fuentes del sitio estático:

```bash
# Inspección de cabeceras del archivo comprimido
curl -k -I https://192.168.233.140/web.zip
# HTTP/1.1 200 OK (Content-Type: application/zip, Content-Length: 57583)

# Descarga e inspección del contenido sin descomprimir
curl -k https://192.168.233.140/web.zip -o web.zip
unzip -l web.zip

# Extracción local en Kali para análisis
mkdir -p ~/Escritorio/ServerWeb/web-source
unzip web.zip -d ~/Escritorio/ServerWeb/web-source
```
* **Contenido:** 11 entradas (102 035 B descomprimido): `index.html`, `aviso-legal.html`, `cookies.html`, `privacidad.html`, `css/styles.css`, `js/main.js` y un favicon.
* **Impacto:** *Artifact Exposure*. Son los fuentes de un sitio estático, código que el navegador de cualquier visitante ya descarga. No hay configuración de servidor, credenciales ni lógica de backend.
* **Búsqueda de secretos en `js/main.js`** (`key|token|secret|pass|api`): solo falsos positivos y un enlace de contacto que el sitio ya publica.
* **Valoración:** la severidad es baja porque el contenido ya era público. Sería media o alta únicamente si el paquete incluyera configuración, claves o código de servidor.

#### 🟡 Hallazgo 2: Archivo Informativo Expuesto (`/README.txt`) — Severidad Baja
* **Impacto:** *Information Disclosure*. Revelaba detalles internos de la estructura del proyecto (`sitio-web-construccion/`), nombres de archivos e instrucciones de desarrollo con Visual Studio Code + Live Server.

#### 🟢 Verificación de Archivos Sensibles y Falsos Positivos
Se ejecutó una prueba automatizada para confirmar que archivos críticos de entorno o repositorios no estuvieran accesibles:

```bash
for path in /.env /.git/HEAD /.git/config /config.js /config.json /package.json /composer.json /server.js /app.js /debug.log /error.log /access.log /backup.zip /backup.tar.gz /web.zip /README.txt
do
  echo "===== $path ====="
  /usr/bin/curl -k -s -o /dev/null -w "%{http_code}\n" "https://192.168.233.140$path"
done
```
* **Resultado:** Todas las rutas sensibles (`.env`, `.git`, backups) devolvieron un código **404 Not Found**, confirmando que esas rutas no están expuestas. Las únicas excepciones fueron los artefactos del ejercicio (`/web.zip` y `/README.txt`).

#### 🟢 Auditoría de JavaScript (`js/main.js`) y DOM XSS
Se analizaron los *sinks* y *sources* potencialmente peligrosos en la lógica cliente:
```bash
grep -inE 'innerHTML|outerHTML|insertAdjacentHTML|document\.write|eval\(|setTimeout|setInterval|location|URLSearchParams|location\.search|location\.hash|localStorage|sessionStorage' js/main.js
```
* **Conclusión:** Aunque se identificó el uso de `modalBody.innerHTML = data.htmlContent;`, el contenido `data.htmlContent` proviene de una estructura estática dentro del propio script sin entrada de datos del usuario (`location.search`, `fetch` o entradas de formulario). **No se identificó un vector de DOM XSS explotable en la implementación actual.**


## 🛡️ 5. Threat Hunting e Investigación de Alertas en Wazuh SIEM

Tras la ráfaga de fuzzing con Gobuster, el servidor **Wazuh Manager (`192.168.233.141`)** registró y correlacionó los eventos en tiempo real.

### A. Métricas Generales del Dashboard
* **Total Alertas Registradas:** ~7031
* **Alertas de Nivel ≥ 12:** 62 (no corresponden a la regla 31151, que es de nivel 10)
* **Fallos de Autenticación:** 16
* **Grupos de Reglas Activados:** `web`, `attack`, `accesslog`, `appsec`, `recon`, `web_scan`, `sca`, `syslog`, `pam`, `authentication_failed`.
* **Alertas de la regla 31151 el 08-oct:** 387 (`ossec-alerts-08.json`).

### B. Inspección del Registro de Alertas (`alerts.json`)
Dado que la ráfaga de escaneo generó un volumen masivo de eventos, se accedió al backend del Manager para consultar la alerta estructurada **Rule 31151** directamente en el log de eventos de Wazuh:

```bash
# Verificación de tamaño de archivos de log en Wazuh Manager
sudo ls -lah /var/ossec/logs/alerts/

# Extracción de los últimos eventos correspondientes a la regla 31151
sudo grep '"id":"31151"' /var/ossec/logs/alerts/alerts.json | tail -5
```
*Nota:* `alerts.json` es el fichero del día en curso. Las alertas del 08-oct están ahora rotadas en `/var/ossec/logs/alerts/2026/Oct/ossec-alerts-08.json`.

### C. Evento JSON Real Recuperado
```json
{
  "timestamp": "2026-10-08T12:55:59.384+0000",
  "rule": {
    "level": 10,
    "description": "Multiple web server 400 error codes from same source ip.",
    "id": "31151",
    "frequency": 14,
    "firedtimes": 387,
    "mitre": {
      "id": ["T1595.002"],
      "tactic": ["Reconnaissance"],
      "technique": ["Vulnerability Scanning"]
    }
  },
  "agent": {
    "id": "001",
    "name": "ubuntu-target-server",
    "ip": "192.168.233.140"
  },
  "manager": {
    "name": "wazuh-server"
  },
  "data": {
    "protocol": "GET",
    "srcip": "192.168.233.136",
    "id": "404",
    "url": "/.git/HEAD"
  },
  "decoder": {
    "name": "web-accesslog"
  },
  "location": "/var/log/nginx/access.log"
}
```

![Descripción de la imagen](../assets/imagen28.png)
---

## 🧠 6. Análisis Técnico de la Regla 31151 y MITRE ATT&CK

1. **Interpretación de la Regla:**
   A pesar de que la descripción literal indica *"Multiple web server 400 error codes..."*, la inspección del objeto `data` confirma que los eventos individuales procesados corresponden a códigos **HTTP 404 Not Found** (`"id": "404"`, solicitudes como `/.git/HEAD`, `/translate.zip`, `/transaction.json`). Wazuh utiliza la regla 31151 como una regla de umbral (*threshold rule*, `frequency` 14) para agrupar múltiples respuestas de error del cliente (rango 4xx) originadas desde la misma IP en un período corto.
2. **Mapeo MITRE ATT&CK:**
   * **Táctica:** Reconnaissance
   * **Técnica:** **T1595.002 (Active Scanning: Vulnerability Scanning)**
3. **Validación del Pipeline SIEM:**
   Queda técnicamente demostrado que las acciones del atacante en Kali (`192.168.233.136`) generan registros en Nginx, los cuales son transmitidos por el Wazuh Agent (`001`), decodificados por `web-accesslog` y alertados con severidad Nivel 10 en el SIEM.
4. **Límites de la Detección (hallazgo):**
   * La regla 31151 se basa en errores 4xx. Las descargas **exitosas** (HTTP 200) de `web.zip` y `README.txt` no generaron ninguna alerta, ni el 08-oct ni el 15-oct (0 coincidencias para `"id":"200","url":"/web.zip"`).
   * Durante los escaneos del 15-oct el agente registró las reglas 202 (cola al 90 %) y 203 (cola llena, *events may be lost*). Por eso el `access.log` de nginx, y no el recuento de Wazuh, es la fuente de verdad.


## 🚨 7. Respuesta a Incidentes y Verificación del Cierre

Los artefactos se erradicaron el **15-oct-2026 a las 20:18:58 UTC** con `sudo rm -f web.zip README.txt` desde `/var/www/homelab/html` (registrado en el journal de sudo). La ventana de exposición observable fue de al menos 7 días y 7 horas.

**Verificación del cierre (todas devolvieron 404):**

| Hora (UTC) | Comprobación |
|---|---|
| 15-oct 20:19:53 / 20:20:07 | `curl -I` (HEAD) a `/web.zip` y `/README.txt` |
| 15-oct 20:20:43-47 | Re-escaneo con Gobuster: ninguno de los dos archivos aparece |
| 15-oct 22:34 | `curl -skI` desde Kali a ambas URL |

```bash
# Re-validación desde Kali
curl -skI https://192.168.233.140/web.zip | head -1
curl -skI https://192.168.233.140/README.txt | head -1
# HTTP/1.1 404 Not Found
```

**Resultado clave:** Wazuh detecta el reconocimiento, pero no la descarga de archivos sensibles. Las medidas propuestas (todas pendientes de implementar y validar) y la cronología completa están en [el informe de incidente](../incident-reports/web-exposure.md).
