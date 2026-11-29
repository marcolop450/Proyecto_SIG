# Spec Delta

## Purpose

Garantizar la integridad referencial, consistencia operativa por tipo de actividad, validación geográfica anti-fraude en servidor y control de acceso basado en roles para el motor de ruteo espacial y las APIs administrativas del sistema.

## ADDED Requirements

### Requirement: Identificación unívoca de órdenes pendientes y ejecutadas
The system SHALL return a unique work-order detail identifier on every pending assignment record and SHALL scope execution updates strictly to that unique work-order identifier so no unrelated or historical records for the same service code are overwritten.

#### Scenario: Consulta de órdenes pendientes incluye identificador único
- **WHEN** un cliente consulta las órdenes pendientes de un técnico por tipo de actividad
- **THEN** cada elemento devuelto incluye un identificador único de detalle válido mayor a cero junto al código fijo y coordenadas de destino

#### Scenario: Registro de ejecución afecta solo a la orden seleccionada
- **WHEN** un técnico registra el resultado de ejecución indicando el identificador único de detalle y el código fijo
- **THEN** el sistema actualiza únicamente ese registro de detalle sin modificar órdenes previas ni de otra actividad asociadas al mismo código fijo

### Requirement: Aislamiento por tipo de actividad en cálculo de rutas
The system SHALL filter accumulated pending assignments by the requested activity type (`Corte` or `Reconexion`) when computing optimal Dijkstra routes so cut and reconnection queues never mix.

#### Scenario: Cálculo de ruta de reconexión con cortes pendientes previos
- **WHEN** un operador calcula una ruta óptima de reconexión para un técnico que posee órdenes de corte pendientes
- **THEN** la ruta acumulada incluye únicamente órdenes pendientes de reconexión más los nuevos códigos cortados seleccionados

### Requirement: Transición automática de estado catastral en cortes y reconexiones
The system SHALL update the meter state in the cadastral registry to `Cortado` (estado 3) when a cut order completes as `Cortado`, and to `Normal` (estado 1) when a reconnection order completes as `Reconectado`.

#### Scenario: Finalización de orden de reconexión
- **WHEN** una orden de trabajo se registra con estado `Reconectado`
- **THEN** el sistema actualiza el código fijo correspondiente a estado Normal (`1`) y registra la fecha y hora de cambio de estado

### Requirement: Validación geográfica anti-fraude en servidor
The system MUST require valid GPS coordinates on every field execution submission and SHALL reject observations or completions whose distance from the registered meter location exceeds the configured proximity tolerance when anti-fraud validation is active.

#### Scenario: Rechazo de reporte remoto de casa cerrada
- **WHEN** un cliente envía la ejecución de una orden como `Observado` con coordenadas GPS ubicadas fuera del radio de tolerancia permitido respecto al medidor
- **THEN** el servidor rechaza la operación con estado HTTP 400 indicando que el técnico debe encontrarse en el lugar del predio

#### Scenario: Aceptación de ejecución dentro del radio permitido
- **WHEN** las coordenadas GPS enviadas se encuentran dentro del radio de tolerancia configurado o sin coordenadas catastrales previas que restringir
- **THEN** el servidor persiste la ejecución, fecha, hora y coordenadas del técnico

### Requirement: Distancia recorrida calculada desde telemetría real
The system SHALL compute total traveled distance dynamically from the ordered GPS telemetry points of the selected worker and date instead of returning a static constant.

#### Scenario: Consulta de monitoreo sin datos o con trayectoria específica
- **WHEN** un usuario consulta el monitoreo de un trabajador para una fecha con posiciones registradas
- **THEN** la distancia total reportada corresponde a la suma geodésica acumulada entre puntos consecutivos de esa jornada

### Requirement: Catálogo dinámico de técnicos y protección RBAC en APIs
The system SHALL populate technician selectors from active user accounts registered with operational roles and MUST restrict administrative and assignment-dispatch API endpoints to authorized roles.

#### Scenario: Acceso anónimo a endpoints administrativos de usuarios o bitácora
- **WHEN** una petición no autenticada o sin rol Administrador solicita los listados de usuarios, roles o bitácora administrativa
- **THEN** el servidor responde con HTTP 401 o HTTP 403 impidiendo la exposición de información interna

#### Scenario: Listado de técnicos en planificación operativa
- **WHEN** un usuario autorizado accede a las vistas de Asignación de Cortes, Reconexiones o Monitoreo
- **THEN** los desplegables muestran los técnicos reales activos registrados en la base de datos según su rol operativo
