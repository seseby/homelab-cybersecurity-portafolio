<h1 align="center">Homelab de ciberseguridad</h1>

<p align="center">Seguridad en Ubuntu Server · Monitorización con Wazuh · Respuesta a incidentes</p>

<p align="center">
  <img alt="Ubuntu" src="https://img.shields.io/badge/Ubuntu-E95420?logo=ubuntu&amp;style=flat-square&amp;logoColor=white">
  <img alt="Wazuh" src="https://img.shields.io/badge/Wazuh-005571?logo=wazuh&amp;style=flat-square&amp;logoColor=white">
  <img alt="NGINX" src="https://img.shields.io/badge/NGINX-009639?logo=nginx&amp;style=flat-square&amp;logoColor=white">
  <img alt="Bash" src="https://img.shields.io/badge/Bash-252525?logo=gnubash&amp;style=flat-square&amp;logoColor=white">
</p>

<p align="center">
  <strong><a href="INCIDENT-REPORT.md">Informe de incidente</a></strong> ·
  <a href="#hitos-del-laboratorio">Hitos</a> ·
  <a href="#pruebas-y-evidencias">Evidencias</a> ·
  <a href="configs/">Configuraciones</a> ·
  <a href="scripts/">Scripts</a>
</p>

Monté un laboratorio en VMware Workstation para proteger un servidor Ubuntu, centralizar sus registros y comprobar qué actividad podía detectar con Wazuh. El proyecto recorre seis prácticas, desde la configuración de SSH hasta la investigación de una exposición controlada de archivos.

## Caso práctico · Dos archivos accesibles por HTTPS

Durante un ejercicio en la red privada del laboratorio, dejé deliberadamente dos archivos de despliegue en el directorio público de Nginx. Quería comprobar si las alertas del SIEM permitían saber qué archivos se habían descargado.

**Wazuh detectó el reconocimiento web. Para confirmar las descargas tuve que consultar el registro de Nginx.**

| Pregunta | Evidencia |
| --- | --- |
| ¿Qué detectó Wazuh? | La regla `31151` generó alertas de nivel 10 sobre 15 durante el reconocimiento. |
| ¿Qué mostraba Nginx? | Las peticiones a `web.zip` y `README.txt` devolvieron HTTP 200 sin generar alertas específicas por las descargas. |
| ¿Cuánto duró la exposición? | Al menos 7 días y 7 horas entre la primera y la última observación conservadas. |
| ¿Cómo comprobé el cierre? | Retiré ambos archivos y realicé cuatro comprobaciones independientes. Todas devolvieron HTTP 404. |

El informe evalúa el impacto del ejercicio como informativo o bajo porque los archivos contenían un sitio estático sin credenciales. El nivel 10 corresponde a la alerta de reconocimiento.

**[Leer la cronología, las evidencias y las conclusiones](INCIDENT-REPORT.md)**

## Arquitectura del laboratorio

El diagrama representa la fase de monitorización en la subred privada `192.168.233.0/24`.

```mermaid
flowchart TD
    A["Administración · Windows"] -->|SSH restringido| U["Ubuntu Server 24.04 LTS · 192.168.233.140"]
    K["Kali Linux · 192.168.233.136"] -->|Pruebas web| U
    U --> N["Nginx · HTTPS"]
    N --> L["Registro de acceso de Nginx"]
    L --> W["Agente Wazuh · 001"]
    W --> M["Wazuh Manager · 192.168.233.141"]
    M --> D["Alertas y panel de Wazuh"]
```

<details>
<summary><strong>Entorno y flujo de registros</strong></summary>

- **Administración.** Las prácticas documentan clientes Windows y Ubuntu. El hito de UFW utiliza `192.168.233.136` como cliente autorizado. En la fase de monitorización, esa dirección identifica a Kali y la estación Windows figura como `192.168.233.1`.
- **Servidor.** OpenSSH utiliza claves Ed25519. UFW controla el acceso y Fail2ban analiza `auth.log`. Nginx sirve el sitio web por HTTPS.
- **Monitorización.** El agente Wazuh lee `/var/log/nginx/access.log`. El servidor central procesa los eventos con el decodificador `web-accesslog` y guarda las alertas en `/var/ossec/logs/alerts/`. El indexador y el panel permiten consultarlas.
- **Pruebas.** Utilicé Nmap, Gobuster, curl y OpenSSL en el entorno virtualizado para comprobar los servicios y revisar sus respuestas.

</details>

## Hitos del laboratorio

| Documentación | Trabajo realizado |
| --- | --- |
| [01 · SSH con claves Ed25519](01-Hardening-Linux-SSH.md) | Verifiqué la configuración efectiva de SSH y el rechazo de conexiones sin clave pública. |
| [02 · Filtrado de tráfico con UFW](02-Firewall-UFW.md) | Comprobé el acceso desde distintos orígenes con una política de denegación de entrada por defecto. |
| [03 · HTTPS con Nginx](03-Servicios-Web-HTTPS-Nginx.md) | Configuré TLS 1.2 y 1.3, la redirección de HTTP a HTTPS y las cabeceras de seguridad. |
| [04 · Protección de SSH con Fail2ban](04-Mitigacion-Fuerza-Bruta-Fail2ban.md) | Revisé el registro de autenticación, las excepciones administrativas y las reglas de bloqueo temporal. |
| [05 · Copias y restauración](05-Automatizacion-Respaldos-Bash-Cron.md) | Programé copias con Bash y cron, con siete días de retención y una prueba de extracción en un directorio temporal. |
| [06 · Detección con Wazuh](06-Deteccion-Monitoreo-Wazuh-SIEM.md) | Integré los registros de Nginx en el SIEM y contrasté las alertas con las peticiones originales. |

## Detección con Wazuh

En el [hito 06](06-Deteccion-Monitoreo-Wazuh-SIEM.md) analicé una ráfaga de peticiones web asociada a la técnica **MITRE ATT&CK T1595.002**. El registro de alertas del 8 de octubre contiene **387 alertas de la regla 31151**. Ese recuento refleja activaciones de la regla y no permite calcular cuántos archivos se descargaron.

Para reconstruir el ejercicio comparé las horas, las rutas solicitadas y los códigos HTTP del registro de acceso con los eventos del SIEM. Así pude distinguir el reconocimiento, las descargas y las comprobaciones posteriores a la retirada.

## Pruebas y evidencias

<details>
<summary><strong>SSH · Rechazo de una conexión sin clave pública</strong></summary>

La prueba sin clave pública permite comprobar el rechazo con `Permission denied (publickey)`.

![SSH · Rechazo de una conexión sin clave pública](assets/imagen11.png)

</details>

<details>
<summary><strong>UFW · Acceso por origen</strong></summary>

La comprobación distingue los puertos web 80 y 443 del acceso restringido a SSH por el puerto 22.

![UFW · Acceso por origen](assets/imagen21.png)

</details>

<details>
<summary><strong>Nginx · Redirección y cabeceras</strong></summary>

Revisé la redirección 301 a HTTPS y las cabeceras de la respuesta.

![Nginx · Redirección y cabeceras](assets/imagen22.png)

</details>

<details>
<summary><strong>Fail2ban · Bloqueo temporal</strong></summary>

La prueba evalúa la reacción ante fallos de autenticación repetidos. La lista de excepciones y las reglas de UFW condicionan el resultado.

![Fail2ban · Bloqueo temporal](assets/imagen23.png)

</details>

<details>
<summary><strong>Copias · Prueba de recuperación</strong></summary>

Extraje la copia en un directorio temporal para revisar los archivos recuperados sin sobrescribir los originales.

![Copias · Prueba de recuperación](assets/imagen24.png)

</details>

<details>
<summary><strong>Wazuh · Estado del agente</strong></summary>

Comprobé el estado del agente 001 y la recepción de eventos en el servidor central.

![Wazuh · Estado del agente](assets/imagen25.png)

</details>

<details>
<summary><strong>Wazuh · Alerta de reconocimiento web</strong></summary>

La regla 31151 identifica la ráfaga de errores web. El registro de acceso permite investigar las peticiones que sí tuvieron éxito.

![Wazuh · Alerta de reconocimiento web](assets/imagen26.png)

</details>

<details>
<summary><strong>Respuesta · Verificación tras la retirada</strong></summary>

Después de retirar los archivos comprobé que sus rutas devolvían HTTP 404.

![Respuesta · Verificación tras la retirada](assets/imagen20.png)

</details>

## Archivos del repositorio

| Recurso | Contenido |
| --- | --- |
| [Informe de incidente](INCIDENT-REPORT.md) | Cronología, evaluación del impacto y verificación de la remediación |
| [SSH](configs/ssh/sshd_config.txt) · [Nginx](configs/nginx/nginx-homelab.txt) · [Fail2ban](configs/jail2ban/jail.local.txt) | Plantillas de configuración adaptadas para su publicación |
| [Script de copias](scripts/backup-homelab.sh) | Automatización en Bash |
| [Capturas](assets/) | Evidencias visuales de las prácticas |

Las plantillas omiten datos sensibles del entorno. Antes de reutilizarlas hay que revisar las rutas, las direcciones autorizadas y las excepciones de cada servicio.

## Lo que aprendí

- **Comprobar la configuración que utiliza el servicio.** Con `sshd -T` revisé los valores efectivos de SSH, incluidos los ajustes de `sshd_config.d/`.
- **Probar el acceso desde varios clientes.** El orden de las reglas de UFW y las excepciones de Fail2ban pueden cambiar el resultado para una misma IP.
- **Revisar también las respuestas de error.** En Nginx utilicé `always` para aplicar las cabeceras de seguridad también a las respuestas 4xx y 5xx.
- **Ensayar la recuperación.** Extraer una copia en una ruta temporal me permitió comprobar qué archivos podía recuperar.
- **Conservar los registros originales.** Para determinar el alcance de la exposición necesité las respuestas HTTP que no habían generado alertas. Repetir las comprobaciones tras la retirada me permitió documentar el cierre.

---

**[Ionut Sebastian Cristea](https://github.com/seseby)** · Estudiante de ASIR · [Portfolio académico](https://github.com/seseby/ASIR)
