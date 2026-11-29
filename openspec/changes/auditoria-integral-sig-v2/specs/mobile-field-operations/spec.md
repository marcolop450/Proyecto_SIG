# Spec Delta

## Purpose

Dotar a la aplicación móvil de campo de integración real con GPS satelital, navegación giro a giro externa, captura fotográfica de respaldo, cálculo de distancia en sitio, soporte completo de cortes y reconexiones, y navegación coherente dentro del APK compilado.

## ADDED Requirements

### Requirement: Geoposicionamiento real, cálculo de distancia y candado GPS obligatorio en campo
The mobile application SHALL acquire real device GPS coordinates for both periodic route telemetry and on-site order verification, display the current distance in meters to the meter destination, and SHALL enforce obtaining fresh GPS coordinates before saving an order or observation.

#### Scenario: Registro de campo con validación GPS y distancia calculada
- **WHEN** el técnico abre una orden pendiente y presiona obtener GPS cerca del inmueble
- **THEN** la aplicación obtiene la ubicación real del sensor del dispositivo, actualiza las coordenadas actuales junto con la distancia en metros al destino y habilita el guardado

#### Scenario: Intento de guardar observación sin capturar GPS actualizado en sitio
- **WHEN** el técnico intenta guardar una orden o una observación de casa cerrada sin haber validado su GPS actual en la orden
- **THEN** la aplicación bloquea el envío y solicita adquirir primero la ubicación GPS real en campo

### Requirement: Navegación externa real y captura fotográfica desde el dispositivo
The mobile application MUST open external turn-by-turn navigation toward the meter coordinates and MUST capture real camera photographs as execution evidence.

#### Scenario: Inicio de navegación guiada hacia el medidor
- **WHEN** el técnico presiona el botón Navegar en el formulario de ejecución de orden
- **THEN** la aplicación lanza el intent de navegación en Google Maps (vehículo, moto o a pie) hacia la latitud y longitud de destino

#### Scenario: Captura fotográfica del medidor
- **WHEN** el técnico presiona el botón para adjuntar evidencia fotográfica
- **THEN** la aplicación abre la cámara del dispositivo, almacena la imagen capturada y permite adjuntar hasta tres fotografías codificadas en el envío

### Requirement: Soporte de órdenes de corte y reconexión sin datos falsos tras completar bandeja
The mobile application SHALL fetch both `Corte` and `Reconexion` assignments for the authenticated technician and SHALL distinguish an empty HTTP 200 list from a network connectivity failure without injecting hardcoded fallback cuts when the queue is legitimately empty.

#### Scenario: Bandeja completada con cero órdenes pendientes en servidor
- **WHEN** el servidor responde HTTP 200 con una lista vacía para las asignaciones pendientes del técnico
- **THEN** la bandeja móvil muestra el estado vacío indicando que no existen órdenes pendientes en lugar de restaurar órdenes ficticias

#### Scenario: Autenticación móvil sin demoras de IPs obsoletas
- **WHEN** el técnico inicia sesión desde la aplicación móvil
- **THEN** el cliente intenta primero la dirección configurada y los entornos locales vigentes sin bloquear el arranque con direcciones IP obsoletas

### Requirement: Navegación lateral móvil coherente y unificación cromática
The mobile application SHALL map every bottom-bar and drawer navigation item to its corresponding screen index and SHALL apply the official `#0F6856` primary palette across headers and drawers.

#### Scenario: Selección de Perfil y Dashboard desde el menú lateral móvil
- **WHEN** el técnico selecciona Perfil o Dashboard desde el menú lateral deslizable
- **THEN** la aplicación navega exactamente a la pantalla elegida manteniendo la identidad visual `#0F6856` de GeoIT Operaciones
