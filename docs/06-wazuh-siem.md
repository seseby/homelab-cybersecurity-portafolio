# 06 · Detección de actividad web con Wazuh

## Objetivo

¿Permiten las alertas de Wazuh saber qué archivos se descargaron? Para comprobarlo dejé `web.zip` y `README.txt` en el directorio público de Nginx durante un ejercicio controlado.

**Wazuh identificó el reconocimiento web. El registro de acceso de Nginx permitió confirmar las solicitudes que obtuvieron los archivos.**

## Entorno y configuración

| Equipo | Función |
| --- | --- |
| Kali Linux · `192.168.233.136` | Origen de la actividad de prueba |
| Ubuntu Server · `192.168.233.140` | Nginx y agente Wazuh `001`, versión 4.14.8 |
| Wazuh Manager · `192.168.233.141` | Decodificación de eventos y generación de alertas |

El panel identifica el servidor como Ubuntu 22.04.5 LTS. Registré el agente `ubuntu-target-server` en el gestor y configuré esta entrada en `/var/ossec/etc/ossec.conf`.

```xml
<localfile>
  <log_format>web-accesslog</log_format>
  <location>/var/log/nginx/access.log</location>
</localfile>
```

<details>
<summary>Estado del servicio y registro del agente</summary>

![Servicio wazuh-agent activo en Ubuntu Server](../assets/imagen25.png)

![Agente 001 activo en el panel con Ubuntu 22.04.5 LTS y Wazuh 4.14.8](../assets/imagen27.png)

</details>

## Validación y evidencias

El 8 de octubre de 2026, el análisis de las respuestas de Nginx mostró dos archivos accesibles mediante HTTPS. Comparé las solicitudes con las alertas del gestor usando la hora UTC, el origen, la ruta y el código HTTP.

| Fuente | Observación | Interpretación |
| --- | --- | --- |
| Registro de Nginx | `GET` con respuesta 200 para ambos archivos | El servidor atendió las solicitudes |
| Archivo de alertas del 8 de octubre | 387 activaciones de la regla `31151` | La regla correlacionó errores web repetidos desde el mismo origen |
| Panel general | 62 alertas de nivel 12 o superior | La regla `31151` es de nivel 10 y queda fuera de ese grupo |
| Agente, 15 de octubre | Reglas `202` y `203` | La cola llegó a saturarse y pudo perder eventos |

![Alerta del 15 de octubre con regla 31151, código 404 y origen 192.168.233.136](../assets/imagen26.png)

<details>
<summary>Evento del 8 de octubre y vista general del panel</summary>

Extracto conservado en las notas de la práctica. La captura anterior corresponde a otra ejecución, el 15 de octubre.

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

![Métricas agregadas del panel de Wazuh para varias reglas](../assets/imagen28.png)

</details>

## Resultado y límites

La regla `31151` agrupa errores 4xx y asocia la actividad a MITRE ATT&CK `T1595.002`. El nivel de la alerta describe la actividad detectada. El impacto de la exposición depende del contenido y de quién accedió a él.

No encontré una alerta específica por la descarga de `web.zip` en los registros revisados. La saturación del agente limita las conclusiones que se pueden extraer del SIEM.

El 15 de octubre retiré los archivos y comprobé que ambas rutas devolvían `404`. El [informe de incidente](../incident-reports/web-exposure.md) detalla los accesos, la revisión del contenido y las medidas pendientes.

---

Anterior · [Copias](../docs/05-backup-restore.md) | [Índice del laboratorio](../README.md) | Siguiente · [Informe de incidente](../incident-reports/web-exposure.md)
