# Proposal

## Why

La auditoría integral del proyecto SIG Segunda Parte ("GeoConsulta / GeoIT Operaciones") frente a la especificación oficial (`INF_442__SIG_2026-10-15_13_30(GMT-4_00).docx`) evidenció defectos críticos que comprometen la integridad de datos, la seguridad por roles (RBAC), la operación en campo con el APK móvil y la usabilidad responsiva en la web. En concreto, existen fallos de lógica en la persistencia y actualización de órdenes de trabajo, validaciones de hardware simuladas en Flutter (GPS, cámara y navegación), endpoints administrativos sin autorización, visores web rotos en pantallas móviles (< 992 px) e inconsistencias visuales con sobrecontexto respecto a la identidad oficial `#0F6856` / `#F4F7F6`.

## What Changes

- **Lógica, integridad de datos y seguridad del backend (`VisorDatosSIG.Application`, `VisorDatosSIG.Infrastructure`, `VisorDatosSIG.Web`)**:
  - Incluir `IdDetalle` en `PuntoRutaDto` y en `ObtenerAsignacionesPendientesAsync` para identificar unívocamente cada orden.
  - Corregir `EjecutarOrdenEnCampoAsync` reemplazando `WHERE IdDetalle = @IdDetalle OR CodFijo = @CodFijo` por filtrado estricto por `IdDetalle` (con respaldo controlado), actualizar `dbo.CodigosFijos.Estado = 1` cuando `EstadoOrden == "Reconectado"`, y exigir validación GPS anti-fraude en servidor (< 150 m desde `dbo.ConfiguracionOpe`).
  - Filtrar pendientes en `CalcularRutaOptimaAsync` por `TipoActividad` para no mezclar órdenes de Corte con Reconexión.
  - Calcular la distancia real mediante Haversine sobre las posiciones en `ObtenerMonitoreoPersonalAsync` en lugar del valor fijo `2584.0`.
  - Consultar los técnicos reales desde `dbo.Usuarios` y `dbo.Roles` en `AsignacionesController` y `MonitoreoController`, eliminando listas hardcodeadas con usuarios inexistentes.
  - **BREAKING**: Proteger los endpoints `/api/admin/*` con `[Authorize(Roles = "Administrador")]` y `/api/asignaciones/guardar` con `[Authorize]`.
- **Frontend Web, Visor 3D, Responsividad y Limpieza de Sobrecontexto (`VisorDatosSIG.Web/Views`)**:
  - Corregir en `Mapa3D/Index.cshtml` el fallo `setLayoutProperty(..., 'line-width', ...)` por `setPaintProperty`, agregar mapa base Google Maps y buscador por `CodFijo`/titular, y renderizar etiquetas reales para la capa de dimensiones y superficie.
  - Convertir los layouts rígidos de `Mapa3D`, `Asignaciones/Cortes`, `Asignaciones/Reconexiones` y `Monitoreo/Personal` (`min-width: 320px/340px` + `overflow: hidden`) en contenedores responsivos apilables/colapsables (`flex-column flex-lg-row`) y barra de reproducción adaptativa; corregir el caso borde `max="-1"` cuando `TotalPosiciones == 0`.
  - Aplicar visibilidad por roles (`User.IsInRole`) en `_Layout.cshtml` y su Drawer móvil, y eliminar enlaces muertos (`javascript:void(0)`).
  - Unificar `Account/Login.cshtml` y `Home/Landing.cshtml` a la paleta oficial `#0F6856` / `#136F63` / `#F4F7F6` y reducir el sobrecontexto extenso en `Home/Landing.cshtml`.
- **Aplicación Móvil Flutter y Recompilación de APK (`VisorDatosSIG.Mobile`)**:
  - Integrar hardware real con `geolocator` (GPS de alta precisión y distancia en metros al destino), `url_launcher` (navegación giro a giro en Google Maps) e `image_picker` (captura real de fotografías del medidor con `CAMERA` y permisos en `AndroidManifest.xml`).
  - Exigir captura GPS real válida antes de guardar cualquier orden u observación de campo.
  - Soportar tanto órdenes de `Corte` como de `Reconexion` en la bandeja móvil, diferenciar respuesta HTTP 200 vacía `[]` de fallo de red (evitando reinyectar 9 órdenes ficticias cuando la bandeja está terminada) y eliminar la IP obsoleta `10.145.172.68:5000` de `ApiService.urlsToTry`.
  - Corregir el índice de navegación del Drawer para Perfil (`_currentIndex = 4`), añadir acceso al Dashboard y alinear los colores e identidad visual móvil con `GeoIT Operaciones` (`#0F6856`).

## Capabilities

### New Capabilities
- `backend-routing-and-security`: Integridad de rutas Dijkstra por `TipoActividad`, trazabilidad única por `IdDetalle`, validación anti-fraude GPS en servidor, cálculo real de telemetría, usuarios dinámicos y control RBAC en APIs.
- `web-responsive-gis-ui`: Corrección del visor WebGL MapLibre 3D (Google Maps, búsqueda, etiquetas de dimensiones), responsividad completa en visores y barra de monitoreo, filtrado de menús por rol y unificación visual `#0F6856` sin sobrecontexto.
- `mobile-field-operations`: Integración nativa Android en Flutter (`geolocator`, `url_launcher`, `image_picker`), cálculo de distancia al medidor, soporte de Cortes y Reconexiones, sincronización real sin falsos fallbacks y navegación móvil coherente.

### Modified Capabilities
<!-- No existen especificaciones previas en openspec/specs/; todas las capacidades se introducen como nuevas. -->

## Impact

- **Backend .NET**: `src/VisorDatosSIG.Application/DTOs/DTOs.cs`, `src/VisorDatosSIG.Infrastructure/Services/DijkstraRoutingService.cs`, `src/VisorDatosSIG.Web/Controllers/ApiController.cs`, `AsignacionesController.cs`, `MonitoreoController.cs`.
- **Frontend Web Razor**: `Views/Shared/_Layout.cshtml`, `Views/Account/Login.cshtml`, `Views/Home/Landing.cshtml`, `Views/Mapa3D/Index.cshtml`, `Views/Asignaciones/Cortes.cshtml`, `Views/Asignaciones/Reconexiones.cshtml`, `Views/Monitoreo/Personal.cshtml`.
- **Móvil Flutter / Android**: `pubspec.yaml`, `android/app/src/main/AndroidManifest.xml`, `lib/models/orden_trabajo.dart`, `lib/services/api_service.dart`, `lib/screens/home_screen.dart`, `lib/screens/cortes_pendientes_screen.dart`, `lib/screens/ejecucion_orden_screen.dart`, y regeneración de `VisorDatosSIG_Mobile.apk`.
- **Documentación**: Sincronización posterior de `04_Documentacion/Manual_Tecnico_GeoIT_Operaciones.*` y `Manual_Usuario_GeoIT_Operaciones.*` tras aplicar los cambios.
