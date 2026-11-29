# Spec Delta

## Purpose

Asegurar el correcto funcionamiento del visor catastral 3D WebGL, la experiencia responsiva completa en navegadores móviles y de escritorio, el filtrado de menús por rol y la unificación visual limpia sin sobrecontexto.

## ADDED Requirements

### Requirement: Completitud funcional y corrección WebGL en el visor catastral 3D
The system SHALL apply valid paint properties on vector layers in the 3D WebGL viewer, display dimension/surface labels cleanly, support switching between `OpenStreetMap`, `Google Maps`, and blank backgrounds, and allow searching directly by fixed code or client name.

#### Scenario: Activación de capa de dimensiones y superficie sin error de ejecución
- **WHEN** el usuario alterna la casilla de Dimensiones y superficie en el visor 3D
- **THEN** el visor actualiza sin errores de consola las propiedades visuales y la visibilidad de etiquetas dimensionales

#### Scenario: Búsqueda de cliente o código fijo en el visor 3D
- **WHEN** el usuario ingresa un código fijo o nombre de titular en el buscador del visor 3D
- **THEN** el mapa enfoca la cámara sobre el predio encontrado y muestra su ficha catastral

### Requirement: Diseño responsivo en visores, planificación y monitoreo web
The system MUST adapt sidebars, map canvases, and the telemetry playback bar cleanly across mobile (< 992 px) and desktop viewports without squeezing the map canvas or causing horizontal overflow.

#### Scenario: Apertura de visores o asignaciones desde un navegador móvil de 375 px
- **WHEN** el usuario abre el visor 3D, asignación de cortes, reconexiones o monitoreo desde un dispositivo móvil
- **THEN** el panel de controles se apila o colapsa mediante un control accesible y el mapa mantiene una altura utilizable sin desbordamiento horizontal

#### Scenario: Reproductor de monitoreo sin posiciones disponibles
- **WHEN** una consulta de monitoreo retorna cero posiciones para la fecha o trabajador seleccionado
- **THEN** la barra de reproducción deshabilita los controles de avance sin asignar límites inválidos al deslizador

### Requirement: Control de acceso visible en navegación web y eliminación de enlaces muertos
The system SHALL render navigation menu sections and administrative entries strictly according to the authenticated user's assigned roles and SHALL exclude non-functional placeholder links.

#### Scenario: Ingreso con usuario con rol Operador o Consultor
- **WHEN** un usuario sin rol Administrador inicia sesión en la aplicación web
- **THEN** la barra de navegación y el menú lateral móvil ocultan las opciones exclusivas de administración de usuarios, roles y bitácora

### Requirement: Identidad visual unificada y reducción de sobrecontexto en acceso web
The system SHALL apply the institutional `#0F6856` / `#136F63` / `#F4F7F6` color palette consistently across login and landing views and SHALL present concise operational summaries without verbose redundant text.

#### Scenario: Navegación desde la portada hacia el inicio de sesión web
- **WHEN** el usuario visita la página de portada o la pantalla de autenticación web
- **THEN** ambas vistas muestran la paleta institucional verde petróleo sobre fondo claro `#F4F7F6` con bloques informativos breves y directos
