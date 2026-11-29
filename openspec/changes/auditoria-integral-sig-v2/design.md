# Design

## Context

El sistema actual ("GeoConsulta / GeoIT Operaciones") opera sobre Clean Architecture (.NET 9 + Dapper + Microsoft SQL Server 2022 espacial EPSG:4326) y un cliente móvil Flutter 3.41.5 compilado con OpenJDK 17 (`C:\Program Files\Microsoft\jdk-17.0.21.21-hotspot`). Véase `proposal.md` para los hallazgos de auditoría y los tres archivos de especificación bajo `specs/` para los contratos de comportamiento exigidos.

Los principales cuellos de botella técnicos observados se concentran en:
- `DijkstraRoutingService.cs` y `ApiController.cs`: ausencia de `IdDetalle` en pendientes, predicado destructivo `OR CodFijo = @CodFijo`, falta de validación de proximidad GPS en servidor, mezcla de actividades y datos estáticos de distancia/técnicos.
- Vistas Razor Web (`_Layout.cshtml`, `Account/Login.cshtml`, `Home/Landing.cshtml`, `Mapa3D/Index.cshtml`, `Asignaciones/*.cshtml`, `Monitoreo/Personal.cshtml`): uso incorrecto de `setLayoutProperty` en MapLibre, barras laterales rígidas sin colapso móvil, falta de buscador y capa Google Maps en 3D, exposición de menús de administración a roles no privilegiados e incoherencia visual `#F5F3EC`/`#B88B2A` vs `#0F6856`/`#F4F7F6`.
- Cliente Flutter (`pubspec.yaml`, `api_service.dart`, `cortes_pendientes_screen.dart`, `ejecucion_orden_screen.dart`, `home_screen.dart`): dependencias de hardware omitidas (GPS, cámara y navegación simulados), fallo en manejo de listas vacías HTTP 200, URLs obsoletas y desfase de índices/colores en el Drawer.

## Goals / Non-Goals

**Goals:**
- Garantizar exactitud transaccional en SQL Server por `IdDetalle` y `TipoActividad`, incorporando transición completa de estados (`Cortado -> 3`, `Reconectado -> 1`) y validación geodésica anti-fraude en servidor (< 150 m configurado en `dbo.ConfiguracionOpe`).
- Asegurar consistencia RBAC de extremo a extremo (UI web filtrada por `User.IsInRole`, endpoints `/api/admin/*` protegidos con `[Authorize(Roles = "Administrador")]`, y soporte de `Corte`/`Reconexion` en el móvil).
- Resolver la responsividad de escritorio y móvil (< 992 px) en todos los visores web sin comprimir el lienzo del mapa ni desbordar la barra de reproducción.
- Reemplazar las simulaciones de la aplicación móvil con paquetes estándar de Flutter (`geolocator`, `url_launcher`, `image_picker`) y recompilar el APK verificable.
- Eliminar el sobrecontexto textual de `Home/Landing.cshtml` y alinear `Login.cshtml`, `Landing.cshtml` y `home_screen.dart` a la identidad visual `#0F6856` / `#136F63` / `#F4F7F6`.

**Non-Goals:**
- No se implementará OCR automático de medidor desde fotografía ni lectura Bluetooth física (es explícitamente opcional en el pliego y queda fuera del alcance de esta corrección).
- No se modificará la calibración de los 6,271 registros de `dbo.CodigosFijos` ni las 578 geometrías de `dbo.Vias` ya validadas en la base de datos.
- No se migrará la autenticación de cookies Web a JWT mientras el cliente móvil pueda autenticarse por `/api/login` + cookie de sesión o token existente; el enfoque se limita a proteger adecuadamente los controladores y endpoints según roles actuales.

## Decisions

### 1. Identidad única de orden (`IdDetalle`) y candado GPS en backend
- **Decisión**: Incorporar `public int IdDetalle { get; set; }` en `PuntoRutaDto`, devolver `d.IdDetalle` desde `ObtenerAsignacionesPendientesAsync`, y cambiar `EjecutarOrdenEnCampoAsync` para actualizar estrictamente por `WHERE IdDetalle = @IdDetalle` (solo usando `CodFijo` como respaldo cuando `IdDetalle <= 0` sobre órdenes pendientes del mismo tipo). Además, consultar las coordenadas destino del código fijo y verificar la distancia Haversine contra `LatitudGPS`/`LongitudGPS` frente al radio configurado en `dbo.ConfiguracionOpe` (150 m por defecto).
- **Alternativa considerada**: Mantener `WHERE IdDetalle = @IdDetalle OR CodFijo = @CodFijo` y validar GPS solo en Flutter. Rechazada porque cualquier falla en `IdDetalle` sobrescribe el historial previo de ese medidor y una validación solo en cliente móvil es trivialmente evadible mediante peticiones HTTP directas.

### 2. Cálculo dinámico de distancia en Monitoreo y catálogo real de técnicos
- **Decisión**: Calcular `DistanciaTotalM` sumando `CalcularDistanciaHaversine` entre cada par consecutivo de `Posiciones` recuperadas de `dbo.SeguimientoGPS` (solo usando la trayectoria demo si la fecha consultada carece de registros). En `AsignacionesController` y `MonitoreoController`, consultar usuarios activos desde `dbo.Usuarios` vinculados a `dbo.UsuariosRoles`/`dbo.Roles`, y cargar la primera lista de pendientes acorde al primer técnico real retornado.
- **Alternativa considerada**: Guardar la distancia precalculada en la tabla de cabecera. Rechazada porque la telemetría se inserta punto a punto cada 120 s desde el móvil; sumar las posiciones ordenadas garantiza exactitud en tiempo real sin columnas redundantes desincronizadas.

### 3. Visor 3D WebGL completo y responsividad web unificada
- **Decisión**:
  - En `Mapa3D/Index.cshtml`, reemplazar `setLayoutProperty('layer-manzanas-line', 'line-width', ...)` por `setPaintProperty`, añadir capa real de símbolos para etiquetas de dimensiones/superficie, agregar la opción de mapa base raster tipo Google Maps/híbrido junto a OpenStreetMap y "Sin fondo", y añadir un buscador rápido en el panel lateral para localizar y centrar cualquier `CodFijo` o titular.
  - En `Mapa3D/Index.cshtml`, `Asignaciones/Cortes.cshtml`, `Asignaciones/Reconexiones.cshtml` y `Monitoreo/Personal.cshtml`, sustituir el contenedor rígido `d-flex` con `aside` `min-width: 340px` por `d-flex flex-column flex-lg-row` con panel lateral colapsable en `< 992px` mediante botón flotante/collapse Bootstrap, asegurando altura mínima del mapa (`min-height: 55vh`) y barra de reproducción adaptable (`flex-wrap`) con protección `Math.Max(0, Model.TotalPosiciones - 1)` en `sliderProgreso`.
- **Alternativa considerada**: Crear vistas Razor separadas para móvil (`*.Mobile.cshtml`). Rechazada para mantener reutilización de componentes única y evitar duplicación de scripts de MapLibre/Leaflet.

### 4. Reducción de sobrecontexto y RBAC en UI Web
- **Decisión**: Proteger el menú `Información Geográfica -> Catálogo de Capas / Usuarios / Bitácora` y los módulos administrativos bajo `@if (User.IsInRole("Administrador"))` en `_Layout.cshtml` (y en el Offcanvas móvil), proteger `Asignaciones`/`Ejecución` para roles `Administrador` u `Operador` según corresponda, y remover los ítems muertos con `javascript:void(0)`. Unificar `Account/Login.cshtml` y `Home/Landing.cshtml` usando los tokens `#0F6856`, `#136F63`, `#F4F7F6`, condensando `Landing.cshtml` a un hero claro, KPIs clave y accesos directos sin bloques extensos redundantes.
- **Alternativa considerada**: Mantener estética dorada `#B88B2A` en Landing/Login. Rechazada porque la propia especificación SIG 2/2026 exige tema claro con acentos verde petróleo oscuro `#0F6856` desde la pantalla de autenticación.

### 5. Integración nativa real en Flutter (`geolocator`, `url_launcher`, `image_picker`)
- **Decisión**: Añadir `geolocator`, `url_launcher` e `image_picker` en `pubspec.yaml`; configurar `CAMERA` y `<queries>` para `geo:`/`https:` en `AndroidManifest.xml`.
  - `_refrescarGps()` y `_enviarPingGPS()` usarán `Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high)` con cálculo y visualización de distancia en metros al destino; `_guardarResultado()` exigirá `_gpsVerificadoEnSitio == true`.
  - `_abrirNavegacionGoogleMaps()` invocará `launchUrl` hacia Google Maps (`https://www.google.com/maps/dir/?api=1&destination=lat,lon`).
  - `_tomarFotografia()` invocará `ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70)` codificando a Base64 real para el envío.
  - `ApiService.obtenerOrdenesPendientes()` aceptará `tipo` (`Corte` o `Reconexion`) y solo usará fallback si ocurre excepción de conectividad, nunca cuando el servidor devuelve HTTP 200 con `[]`.
  - Corregir `home_screen.dart` para mapear Perfil al índice `4`, incluir Dashboard (`3`) en el Drawer y usar `#0F6856` como color institucional.
- **Alternativa considerada**: Conservar diálogos simulados para evitar dependencias nativas. Rechazada porque incumple los requisitos explícitos de navegación giro a giro, fotografía del medidor y validación GPS obligatoria en Android.

## Risks / Trade-offs

- **Permisos y emulador Android sin sensor GPS activo** -> `Geolocator` puede lanzar excepción o demorar si los servicios de ubicación están apagados en el dispositivo; mitigar con verificación previa de `isLocationServiceEnabled()`/`checkPermission()` y mensajes claros al usuario para habilitar GPS.
- **Dependencia de acceso al endpoint por HTTP desde APK en red local** -> Si cambia la IP de la PC host (`192.168.1.10`), la app móvil podría no conectar; mitigar permitiendo configurar la URL en ajustes avanzados o login manteniendo `192.168.1.10:5000` primero, y eliminando la IP muerta `10.145.172.68:5000`.
- **Protección `[Authorize(Roles = "Administrador")]` en `/api/admin/*`** -> La vista móvil `AdminScreen` requiere enviar la cookie de sesión válida; verificar que `ApiService` reenvíe `sessionCookie` en todas las llamadas administrativas y de asignaciones.
- **Compilación APK con JDK correcto** -> Gradle 8.14 falla con JDK 25/26; ejecutar siempre `flutter build apk` con `JAVA_HOME="C:\Program Files\Microsoft\jdk-17.0.21.21-hotspot"`.

## Migration Plan

1. Aplicar correcciones de backend (`.Application`, `.Infrastructure`, `.Web/Controllers`) y validar compilación con `dotnet build`.
2. Aplicar correcciones de vistas web (`_Layout.cshtml`, `Login`, `Landing`, `Mapa3D`, `Asignaciones`, `Monitoreo`) y verificar en 1366x768 y 375x812.
3. Actualizar dependencias y código Flutter, ejecutar `flutter analyze` y compilar APK con OpenJDK 17, actualizando `VisorDatosSIG_Mobile.apk` y `04_Documentacion/VisorDatosSIG_Mobile.apk`.
4. Sincronizar los manuales en `04_Documentacion/` tras verificar todo en ejecución.
