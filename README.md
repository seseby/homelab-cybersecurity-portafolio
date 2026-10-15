# Laboratorio de Ciberseguridad en Ubuntu Server

Laboratorio práctico de ciberseguridad defensiva y SecOps enfocado en **hardening de infraestructura Linux**, seguridad web HTTPS, prevención de ataques de fuerza bruta, **monitoreo centralizado con Wazuh SIEM**, correlación de eventos con **MITRE ATT&CK** y **respuesta a incidentes (IR)** con pruebas de restauración.

| Parámetro                       | Detalle                                                                                                                                                                                                                                                         |
| :------------------------------ | :-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| **Estado**                      | ![Estado](https://img.shields.io/badge/Estado-En_Progreso-yellow)                                                                                                                                                                                               |
| **Plataforma**                  | VMware Workstation (Host: Windows 11)                                                                                                                                                                                                                           |
| **Segmentación de Red**         | Subred Virtual Privada (`192.168.233.0/24`)                                                                                                                                                                                                                     |
| **Nodos & Sistemas Operativos** | • **Ubuntu Server 24.04 LTS** (`192.168.233.140` — Servidor )  <br>• **Kali Linux** (`192.168.233.136` — Auditoría / Pentesting)  <br>• **Wazuh Manager** (`192.168.233.141` — SIEM Centralizado)  <br>• **Windows 10 Host** (`192.168.233.1` — Administración) |
| **Hardening & Servicios**       | Linux SSH (Ed25519) \| Firewall UFW \| Nginx HTTPS (TLS 1.2/1.3) \| Fail2ban \| Respaldos (Bash + Cron)                                                                                                                                                         |
| **SIEM & Monitoreo**            | Wazuh Agent & Manager \| Ingesta `access.log` \| Correlación MITRE ATT&CK (T1595.002)                                                                                                                                                                           |
| **Herramientas de Auditoría**   | Nmap \| Gobuster \| Curl \| OpenSSL                                                                                                                                                                                                                             |
| **Enfoque / Dominio**           | **Blue Team / SecOps:** Hardening de Infraestructura, Detección de Amenazas y Respuesta a Incidentes (IR)                                                                                                                                                       |


---

## 🎯 Descripción y Objetivos

Este proyecto documenta la implementación, hardening y monitoreo continuo de controles de seguridad en un entorno Linux. El objetivo principal es aplicar el principio de mínimo privilegio, detectar amenazas con Wazuh SIEM y validar técnicamente la respuesta ante accesos no autorizados.

---

## 📊 Resumen Ejecutivo

* **Hardening SSH:** Autenticación exclusiva por clave asimétrica Ed25519 y desactivación efectiva de contraseñas.
* **Firewall con UFW:** Política por defecto de denegación (`default deny`) y restricción de acceso SSH únicamente desde direcciones IP autorizadas (administración y auditoría).
* **Servidor Web HTTPS:** Servidor Nginx con TLS 1.2/1.3, redirección 301 obligatoria y cabeceras de seguridad HTTP activas (`always`).
* **Prevención de Fuerza Bruta:** Fail2ban monitoreando registros de autenticación (`auth.log`) con bloqueo automático de IPs y lista blanca administrativa (`ignoreip`).
* **Automatización de Respaldos:** Script en Bash ejecutable por `cron` que empaqueta configuraciones críticas y realiza verificaciones de restauración.
* **Monitoreo Centralizado SIEM (Wazuh):** Despliegue del agente de Wazuh en Ubuntu Server e ingesta en tiempo real de registros web (`access.log`) vinculados al servidor central (`192.168.233.141`).
* **Detección de Amenazas y Mapeo MITRE:** Captura automatizada de pruebas de reconocimiento web (Nmap y Gobuster) desde Kali Linux, activando alertas de severidad alta (Regla 31151) y correlación con el marco **MITRE ATT&CK (T1595.002)**.
* **Respuesta a Incidentes y Remediación:** Ejecución del ciclo de vida completo de incidentes (IR) mitigando la vulnerabilidad de exposición de código mediante la eliminación física de artefactos (`web.zip` y `README.txt`) y re-validación del estado `HTTP 404 Not Found` desde Kali Linux.

---

## 🏗️ Arquitectura del Laboratorio

```text
┌─────────────────────────────────┐        ┌─────────────────────────────────┐
│  Cliente de Administración Win  │        │      Kali Linux (Atacante)      │
│        IP: 192.168.233.1        │        │       IP: 192.168.233.136       │
│                                 │        │           User: seby            │
└────────────────┬────────────────┘        └────────────────┬────────────────┘
                 │                                          │
                 │ SSH 22/tcp (restringido por IP)          │ Nmap/Gobuster/Curl
                 │ HTTP 80 / HTTPS 443                      │
                 └────────────────────┬─────────────────────┘
                                      ▼
                 ┌─────────────────────────────────────────┐
                 │  Ubuntu Target Server (001)             │
                 │  IP: 192.168.233.140                    │
                 ├─────────────────────────────────────────┤
                 │  • OpenSSH (Hardened - solo Ed25519)    │
                 │  • UFW (filtro por IP/puerto)           │
                 │  • Nginx (HTTPS + headers)              │
                 │  • Fail2ban (análisis de auth.log)      │
                 │  • Backup & Restore (Bash + cron)       │
                 │  • /var/log/nginx/access.log            │
                 │  • Wazuh Agent v4.14.8-1                │
                 └────────────────────┬────────────────────┘
                                      │ Logs (Agent → Manager)
                                      ▼
                 ┌─────────────────────────────────────────┐
                 │  Wazuh Manager Server                   │
                 │  IP: 192.168.233.141                    │
                 ├─────────────────────────────────────────┤
                 │  • Wazuh Manager (wazuh-server)         │
                 │  • Decoder: web-accesslog               │
                 │  • Motor de reglas y alertas            │
                 │  • /var/ossec/logs/alerts/              │
                 │  • Indexer + Dashboard (443)            │
                 └─────────────────────────────────────────┘
```

---

## 📚 Hitos del Proyecto

1. **[Hito 01: Hardening de SSH](01-Hardening-Linux-SSH.md)** — Configuración de claves Ed25519, desactivación de accesos por contraseña y verificación de la configuración efectiva en tiempo de ejecución (`sshd -T`).
2. **[Hito 02: Firewall y Control de Acceso con UFW](02-Firewall-UFW.md)** — Reglas restrictivas por IP de origen, eliminación de redundancias y política global de denegación entrante.
3. **[Hito 03: Servicios Web Seguros con Nginx y TLS](03-Servicios-Web-HTTPSS-Nginx.md)** — Implementación de certificados TLS, cifrados seguros, redirección HTTP a HTTPS y cabeceras de protección.
4. **[Hito 04: Prevención de Fuerza Bruta con Fail2ban](04-Mitigacion-Fuerza-Bruta-Fail2ban.md)** — Protección contra ataques de diccionario basada en análisis de logs, jaulas personalizadas y exclusión de la IP administrativa.
5. **[Hito 05: Respaldos Automatizados y Prueba de Restauración](05-Automatizacion-Respaldos-Bash-Cron.md)** — Script en Bash para empaquetado de datos/configuraciones, programación en `cron` y prueba de extracción de recuperación.
6. **[Hito 06: Monitoreo SIEM y Auditoría Web con Wazuh](06-Deteccion-Monitoreo-Wazuh-SIEM.md)**  (ver [informe de incidente](INCIDENT-REPORT.md))— Despliegue de agente Wazuh, ingesta de logs de Nginx (`access.log`), auditoría de seguridad con Nmap/Gobuster y detección de eventos en tiempo real con mapeo MITRE ATT&CK (T1595.002).

---

## 🧪 Pruebas y Evidencias (Testing & Evidence)

| Control Evaluado          | Escenario de Prueba                                                                                       | Resultado Esperado                                                                       | Evidencia Visual                                 |
| :------------------------ | :-------------------------------------------------------------------------------------------------------- | :--------------------------------------------------------------------------------------- | :----------------------------------------------- |
| **SSH Hardening**         | Conexión con `PubkeyAuthentication=no`                                                                    | Rechazo con `Permission denied (publickey)`                                              | ![Descripción de la imagen](assets/imagen11.png) |
| **UFW Firewall**          | Escaneo de puertos y verificación de tabla                                                                | Solo puertos 80, 443 (Anywhere) y 22 (solo 192.168.233.1, IP de administración) abiertos | ![Descripción de la imagen](assets/imagen21.png) |
| **Nginx HTTPS**           | Inspección de cabeceras HTTP con `curl -I`                                                                | Redirección 301 a HTTPS y presencia de cabeceras de seguridad                            | ![Descripción de la imagen](assets/imagen22.png) |
| **Fail2ban**              | Intentos fallidos repetidos por SSH desde Kali (con regla UFW temporal para la prueba, eliminada después) | Bloqueo de la IP atacante y registro en `jail.local`                                     | ![Descripción de la imagen](assets/imagen23.png) |
| **Respaldos**             | Ejecución de script y descompresión en `/tmp`                                                             | Generación del `.tar.gz` e integridad de archivos comprobada                             | ![Descripción de la imagen](assets/imagen24.png) |
| **Wazuh SIEM & Ingesta**  | Agente Wazuh monitorizando `/var/log/nginx/access.log`                                                    | Estado del agente `Active` (001) y recepción continua de eventos en el Manager           | ![Descripción de la imagen](assets/imagen25.png) |
| **Detección Web & MITRE** | Escaneo de directorios con Gobuster y Nmap desde Kali Linux                                               | Alerta de severidad alta (Regla 31151) y correlación con **MITRE ATT&CK T1595.002**      | ![Descripción de la imagen](assets/imagen26.png) |
| **Remediación & IR**      | Eliminación de `web.zip`/`README.txt` y re-evaluación con `curl`/`Gobuster`                               | Respuesta `HTTP 404 Not Found` y confirmación de cierre de la vulnerabilidad             | ![Descripción de la imagen](assets/imagen20.png) |

---

## 📁 Estructura del Repositorio

```text
homelab-cybersecurity
│
├── 01-Hardening-Linux-SSH
├── 02-Firewall-UFW
├── 03-Servicios-Web-HTTPS-Nginx
├── 04-Mitigacion-Fuerza-Bruta-Fail2ban
├── 05-Automatizacion-Respaldos-Bash-Cron
│── 06-Deteccion-Monitoreo-Wazuh-SIEM
├── INCIDENT-REPORT
├── configs/
│   ├── jail2ban
│	│	└── jail.local
│   ├── nginx
│	│	└── nginx-homelab
│   └── ssh
│		└── sshd_config
│
├── scripts/
│   └── backup-homelab.sh
│
├── assets/
│   
│
├── LICENSE
└── README.md
```

> **Nota sobre configuraciones:** Los archivos almacenados en la carpeta `configs/` corresponden a plantillas de ejemplo sanitizadas. Se han retirado o neutralizado claves privadas, contraseñas y valores específicos del entorno.

---

## 🚀 Hoja de Ruta (Roadmap)

### Fase 1 — Hardening de Infraestructura

- [x] SSH Hardening 
- [x] UFW Firewall 
- [x] Nginx + HTTPS -
- [x]  Fail2ban 
- [x] Backup & Restore

### Fase 2 — Detección y Monitoreo

- [x] Wazuh SIEM

### Fase 3 — Simulación de Ataques

- [x] Nmap 
- [x] Gobuster

### Fase 4 — Respuesta a Incidentes

- [x] Incident investigation 
- [x] Detection → Analysis → Containment → Recovery
---

## 🧠 Lo que aprendí

Este proyecto me ha permitido comprender y poner a prueba los siguientes principios clave:

* **La configuración efectiva debe validarse en runtime:** Un archivo de configuración como `sshd_config` no garantiza el comportamiento final si existen archivos secundarios que lo sobrescriben (`sshd_config.d/`). Evaluar con `sshd -T` es indispensable.
* **Las reglas de firewall deben probarse desde múltiples orígenes:** Verificar un firewall implica comprobar tanto que la IP autorizada puede conectarse como que cualquier otra IP es bloqueada. 
* **En UFW el orden de las reglas importa:** se evalúan de arriba abajo y gana la primera que coincide. Por eso el `REJECT` que Fail2ban inserta para una IP se aplica aunque exista un `ALLOW` posterior para esa misma IP.
* **Las cabeceras de seguridad requieren la directiva `always`:** En Nginx, si no se especifica `always;` al definir las cabeceras `add_header`, estas no se enviarán en páginas de error (4xx/5xx).
* **Un respaldo solo es válido si se ha probado su restauración:** La creación de archivos `.tar.gz` es únicamente la mitad del proceso; comprobar la integridad en una extracción de prueba es lo que garantiza la recuperación.
* **La visibilidad centralizada (SIEM) transforma registros dispersos en inteligencia de amenazas:** Ingestar telemetría en Wazuh permite correlacionar ráfagas de escaneo y mapearlas automáticamente al marco **MITRE ATT&CK (T1595.002)** para detectar tácticas de reconocimiento en tiempo real.
* **El ciclo de Respuesta a Incidentes exige re-validar la remediación:** Identificar una brecha no es suficiente; el ciclo de vida del incidente solo se cierra tras la contención y la verificación mediante re-escaneo (`curl -I` / `Gobuster`) confirmando el estado `HTTP 404 Not Found`.
* **Los controles de seguridad deben ser medibles y reproducibles:** Documentar los comandos de verificación y las salidas reales aporta transparencia y rigor técnico a la administración de sistemas.

---

## 📜 Licencia

Este proyecto está bajo la Licencia **MIT** - consulta el archivo [LICENSE](LICENSE.md) para más detalles.
