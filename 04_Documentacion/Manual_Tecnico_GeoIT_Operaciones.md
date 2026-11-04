# UNIVERSIDAD AUTONOMA GABRIEL RENE MORENO
## FACULTAD DE CIENCIAS DE LA COMPUTACION Y TELECOMUNICACIONES
### CARRERA DE INGENIERIA EN SISTEMAS / INFORMATICA

---

# MANUAL TECNICO DE ARQUITECTURA Y DISENO DEL SISTEMA
## SISTEMA INTEGRAL SIG: "GeoConsulta / GeoIT Operaciones"
### Gestion Catastral, Planificacion Operativa de Redes y Monitoreo Geoespacial en Tiempo Real

---

**Materia:** Sistemas de Informacion Geografica (INF442 - DI)  
**Periodo Academico:** II/2026  
**Docente Guia:** Ing. Perez Ferreira Ubaldo  

**Equipo de Desarrollo (Orden Alfabetico):**
1. Guzman Justiniano, Nohelia - Registro: 222049367
2. Jimenez Duarte, Nils Jonathan - Registro: 222008741
3. Lopez Velasquez, Marco Alejandro - Registro: 222008891
4. Quispe Tito, Jorge Gabriel - Registro: 222009527

**Fecha:** Noviembre de 2026  
**Santa Cruz de la Sierra - Bolivia**

---

## 1. INTRODUCCION Y ALCANCE TECNICO

El presente Manual Tecnico documenta de forma exhaustiva el diseno estructural, los modelos de datos espaciales y relacionales, la topologia de componentes y los algoritmos fundamentales que componen el sistema **GeoConsulta / GeoIT Operaciones** (Proyecto 2/2026).

El proposito fundamental del sistema es proveer una infraestructura tecnologica integral para la administracion territorial, planificacion de servicios publicos y ejecucion de operaciones en campo (cortes y reconexiones de medidores de agua potable). Se compone de dos bloques coordinados:

1. **Plataforma Web Central (GeoIT Operaciones - Visor Geografico):**
   - Sistema de autenticacion con control de acceso basado en roles (Administrador, Operador, Tecnico).
   - Tablero de control ejecutivo (Dashboard General) con 6 Indicadores Clave de Desempeno (KPIs) territoriales y graficos interactivos de estado catastral.
   - Visor Catastral Tridimensional (MapLibre GL JS con WebGL) proyectado en WGS 84 (EPSG:4326), con alternancia 2D/3D, control de capas vectoriales independientes (vias, lotes, manzanas, codigos fijos) y selector de base cartografica (OpenStreetMap y modo sin fondo).
   - Modulos de Planificacion Operativa de Asignacion de Cortes y Reconexiones, integrando el motor de calculo de rutas optimas basado en el algoritmo de Dijkstra sobre la red vial digitalizada (`dbo.Vias`).
   - Modulo de Control Operativo y Monitoreo de Personal en Tiempo Real con reproductor historico (playback) de trayectorias, telemetria de avance y deteccion de paradas operativas.

2. **Aplicacion Movil de Campo (GeoIT Operaciones - Operaciones Moviles):**
   - Aplicacion movil para dispositivos Android construida sobre Flutter 3.41.
   - Modulo de autenticacion restringido a tecnicos de campo con retencion de sesion segura.
   - Bandeja de trabajo con asignaciones activas, navegacion asistida por geoposicionamiento satelital.
   - Motor de telemetria en segundo plano con emision periodica configurable (120 segundos) hacia la base de datos central.
   - Formulario de ejecucion con captura obligatoria de coordenadas GPS (verificacion de proximidad al predio antes de registrar novedades como "casa cerrada"), clasificacion de resultado (Cortado / Observado) y captura de evidencia fotografica.

---

## 2. ARQUITECTURA GENERAL DEL SISTEMA

### 2.1 Patron Arquitectonico Clean Architecture (N-Capas)

El diseno del nucleo del backend sigue rigurosamente los principios de la Arquitectura Limpia (Clean Architecture), desacoplando las reglas de negocio de la infraestructura de persistencia y de la capa de presentacion.

```mermaid
flowchart TD
    subgraph CapaPresentacion["Capa de Presentacion"]
        WebMVC["ASP.NET Core 9 MVC & Razor Views"]
        WebAPI["Controlador REST API (/api/*)"]
        MobileApp["Flutter Mobile App (Android APK)"]
    end

    subgraph CapaAplicacion["Capa de Aplicacion"]
        RoutingService["Dijkstra Routing & Optimization Engine"]
        KpiService["Territorial KPI & Metric Engine"]
        TrackingService["GPS Telemetry & Playback Service"]
        AssignmentService["Work Order Management Service"]
        DTOs["Data Transfer Objects (DTOs)"]
    end

    subgraph CapaDominio["Capa de Dominio"]
        Entities["Entidades de Negocio (CodigoFijo, Via, Asignacion, OrdenTrabajo)"]
        Enums["Enumeraciones y Constantes de Dominio"]
        Interfaces["Interfaces de Repositorios y Servicios"]
    end

    subgraph CapaInfraestructura["Capa de Infraestructura y Datos"]
        DapperContext["Dapper ORM & Spatial Query Execution"]
        SQLServer[("Microsoft SQL Server 2022 Spatial (EPSG:4326)")]
        LocalNetwork["TCP/IP Network (192.168.1.10:5000)"]
    end

    MobileApp -->|HTTP/REST JSON| WebAPI
    WebMVC --> CapaAplicacion
    WebAPI --> CapaAplicacion
    CapaAplicacion --> CapaDominio
    CapaInfraestructura -.->|Implementa| Interfaces
    CapaAplicacion --> CapaInfraestructura
    DapperContext --> SQLServer
```

### 2.2 Componentes Cartograficos y Motores de Renderizado

1. **MapLibre GL JS (Visor Catastral 3D):**
   - Utiliza WebGL 2.0 para renderizar simultaneamente miles de poligonos vectoriales de predios, vias y manzanas con aceleracion por GPU.
   - Proyeccion nativa: WGS 84 / EPSG:4326 en coordenadas geograficas decimales.
   - Control de inclinacion (pitch de 0 a 60 grados) y orientacion azimutal de camara (bearing 0 a 360 grados).
   - Carga dinamica de GeoJSON servido por los endpoints de la API web.

2. **Leaflet JS (Planificacion de Rutas y Monitoreo):**
   - Motor ligero de mapas 2D para visualizacion precisa de nodos de parada, marcadores numerados secuenciales y trayectorias continuas.
   - Dibujo de polilineas sobre calles reales digitalizadas.
   - Renderizado interactivo de animaciones de vehiculos/personal en campo con marcadores de estado dinamico (en recorrido / detenido).

---

## 3. DIAGRAMA DE BASE DE DATOS (MODELO ENTIDAD-RELACION)

La base de datos relacional y geoespacial se implementa en **Microsoft SQL Server (BD: `VisorDatosSIG`)**, haciendo uso de tipos espaciales `geometry` y representaciones textuales estandarizadas WKT (`Well-Known Text`) proyectadas en WGS 84 (EPSG:4326).

```mermaid
erDiagram
    dbo_Vias ||--o{ dbo_Vias : "interconecta"
    dbo_CodigosFijos ||--o{ dbo_DetalleAsignacion : "asociado_a"
    dbo_Usuarios ||--o{ dbo_Asignaciones : "recibe_asignacion"
    dbo_Usuarios ||--o{ dbo_SeguimientoGPS : "emite_telemetria"
    dbo_Asignaciones ||--|{ dbo_DetalleAsignacion : "contiene"
    dbo_Manzanas ||--o{ dbo_Lotes : "contiene_predios"
    dbo_Lotes ||--o{ dbo_CodigosFijos : "contiene_medidores"

    dbo_Vias {
        int Id PK "Identificador de tramo vial"
        string Nombre "Denominacion de la via o calle"
        string TipoVia "Avenida, Calle, Pasaje, Radial"
        string Sentido "Doble sentido, Unico"
        decimal Ancho "Ancho promedio en metros"
        geometry Geom "Geometria vectorial LineString/MultiLineString"
        string WKT "Representacion textual espacial EPSG:4326"
    }

    dbo_CodigosFijos {
        int CodFijo PK "Codigo fijo del medidor catastral"
        int CodEstado FK "1=Normal, 2=Para Corte, 3=Cortado, 4=Baja Parcial, 5=Baja Total"
        string Titular "Nombre del propietario o abonado"
        string CodMz "Codigo de Manzana"
        string CodLote "Codigo de Lote catastral"
        decimal Latitud "Coordenada latitud WGS 84"
        decimal Longitud "Coordenada longitud WGS 84"
        decimal UltimaLectura "Ultimo consumo registrado en m3"
        decimal SaldoDeuda "Monto acumulado por servicio de agua"
    }

    dbo_Asignaciones {
        int Id PK "Identificador unico de la orden de ruteo"
        string TipoAsignacion "Corte, Reconexion, Lecturacion"
        string UsuarioTecnico "Identificador de usuario de campo asignado"
        datetime FechaAsignacion "Fecha y hora del despacho"
        string Estado "Pendiente, EnProceso, Finalizado"
        int TotalPuntos "Cantidad de codigos asignados"
        decimal LatitudPartida "Coordenada origen seleccionada en mapa"
        decimal LongitudPartida "Coordenada origen seleccionada en mapa"
        string GeometriaRutaWKT "Polilinea calculada con Dijkstra sobre vias"
    }

    dbo_DetalleAsignacion {
        int Id PK "Identificador secuencial del detalle"
        int AsignacionId FK "Referencia a la asignacion de trabajo"
        int CodFijo FK "Codigo fijo del abonado a intervenir"
        int OrdenSecuencia "Posicion optima en la ruta (1..N)"
        string EstadoEjecucion "Pendiente, Ejecutado, Observado"
        datetime FechaEjecucion "Marca temporal de la accion de campo"
        decimal LatitudGPS "Latitud capturada obligatoriamente en campo"
        decimal LongitudGPS "Longitud capturada obligatoriamente en campo"
        decimal LecturaCorte "Lectura del cuadrante del medidor"
        string Observacion "Detalle u observacion técnica"
        string FotosEvidencia "JSON con URIs de fotos capturadas"
    }

    dbo_SeguimientoGPS {
        int Id PK "Identificador de reporte de telemetria"
        string UsuarioTecnico "Identificador del personal monitoreado"
        datetime FechaHora "Marca temporal del reporte (telemetria 120s)"
        decimal Latitud "Posicion satelital actual"
        decimal Longitud "Posicion satelital actual"
        decimal VelocidadKmH "Velocidad calculada"
        string Actividad "En desplazamiento, Detenido en corte, etc."
        int OrdenActual "Ultima orden de trabajo atendida"
    }

    dbo_ConfiguracionOpe {
        string Clave PK "Identificador de parametro del sistema"
        string Valor "Valor del parametro de configuracion"
        string Descripcion "Finalidad tecnica del ajuste"
    }

    dbo_Manzanas {
        int Id PK "Identificador unico de manzana"
        string Codigo "Codigo catastral de manzana"
        geometry Geom "Poligono espacial de la manzana"
    }

    dbo_Lotes {
        int Id PK "Identificador unico de lote"
        string Codigo "Codigo catastral de lote"
        string Manzana "Codigo de manzana padre"
        geometry Geom "Poligono espacial del predio"
        decimal SuperficieM2 "Superficie calculada en metros cuadrados"
    }
```

---

## 4. DIAGRAMA DE CLASES DEL SISTEMA

El diagrama de clases modela los componentes centrales organizados segun sus responsabilidades en el ecosistema .NET (Backend) y Dart/Flutter (Frontend Movil).

```mermaid
classDiagram
    class CodigoFijo {
        +int CodFijo
        +int CodEstado
        +string Titular
        +string CodMz
        +string CodLote
        +double Latitud
        +double Longitud
        +double UltimaLectura
        +double SaldoDeuda
        +bool EstaHabilitadoParaCorte()
        +bool EstaHabilitadoParaReconexion()
    }

    class Via {
        +int Id
        +string Nombre
        +string TipoVia
        +string Sentido
        +double Ancho
        +string WKT
        +List~Coordenada~ ObtenerNodosGeometria()
    }

    class Asignacion {
        +int Id
        +string TipoAsignacion
        +string UsuarioTecnico
        +DateTime FechaAsignacion
        +string Estado
        +int TotalPuntos
        +double LatitudPartida
        +double LongitudPartida
        +string GeometriaRutaWKT
        +List~DetalleAsignacion~ Detalles
        +void AgregarPunto(CodigoFijo abonado, int orden)
    }

    class DetalleAsignacion {
        +int Id
        +int AsignacionId
        +int CodFijo
        +int OrdenSecuencia
        +string EstadoEjecucion
        +DateTime? FechaEjecucion
        +double? LatitudGPS
        +double? LongitudGPS
        +double? LecturaCorte
        +string Observacion
        +List~string~ FotosEvidencia
        +bool ValidarProximidad(double radioToleranciaMts)
    }

    class SeguimientoGPS {
        +int Id
        +string UsuarioTecnico
        +DateTime FechaHora
        +double Latitud
        +double Longitud
        +double VelocidadKmH
        +string Actividad
        +int OrdenActual
    }

    class IDijkstraRoutingService {
        <<interface>>
        +CalcularRutaOptima(CalcularRutaRequestDto request) Task~RutaCalculadaDto~
        +GuardarAsignacion(GuardarAsignacionRequestDto request) Task~bool~
        +ObtenerPendientesUsuario(string usuario) Task~List~DetalleAsignacion~~
        +ObtenerRecorridoMonitoreo(string usuario, DateTime fecha) Task~MonitoreoRecorridoDto~
        +RegistrarEjecucion(RegistrarEjecucionOrdenDto request) Task~bool~
        +RegistrarTelemetriaGPS(PosicionGpsDto posicion) Task~bool~
    }

    class DijkstraRoutingService {
        -string _connectionString
        -GrafoVial _grafoMemoria
        -ConstruirGrafoVial() void
        -EncontrarNodoMasCercano(double lat, double lon) NodoGrafo
        -EjecutarDijkstra(NodoGrafo origen, NodoGrafo destino) List~Coordenada~
        -OrdenarPuntosNearestNeighbor(Punto partida, List~Punto~ puntos) List~Punto~
    }

    class ApiController {
        -IDijkstraRoutingService _routingService
        +ObtenerKpisDashboardGeneral() IActionResult
        +CalcularRuta(CalcularRutaRequestDto dto) Task~IActionResult~
        +GuardarAsignacion(GuardarAsignacionRequestDto dto) Task~IActionResult~
        +ObtenerAsignacionesPendientes(string usuario) Task~IActionResult~
        +ObtenerRecorridoMonitoreo(string usuario, string fecha) Task~IActionResult~
        +RegistrarEjecucionOrden(RegistrarEjecucionOrdenDto dto) Task~IActionResult~
        +RegistrarTelemetria(PosicionGpsDto dto) Task~IActionResult~
    }

    class FlutterApiService {
        +String baseUrl
        +login(String usuario, String password) Future~Usuario~
        +obtenerCortesPendientes(String usuario) Future~List~OrdenTrabajo~~
        +enviarTelemetriaGps(PosicionGps posicion) Future~bool~
        +ejecutarOrdenCorte(EjecucionOrden ejecucion) Future~bool~
    }

    class OrdenTrabajo {
        +int id
        +int codFijo
        +int ordenSecuencia
        +String titular
        +String codMz
        +String codLote
        +double latitud
        +double longitud
        +double saldoDeuda
        +String estado
    }

    IDijkstraRoutingService <|.. DijkstraRoutingService : implements
    ApiController --> IDijkstraRoutingService : utilizes
    Asignacion "1" *-- "*" DetalleAsignacion : contains
    DijkstraRoutingService ..> Asignacion : manages
    DijkstraRoutingService ..> Via : analyzes
    DijkstraRoutingService ..> CodigoFijo : sequences
    FlutterApiService ..> OrdenTrabajo : deserializes
```

---

## 5. ALGORITMO DE RUTEO ESPACIAL DIJKSTRA SOBRE LA RED VIAL

El modulo de planificacion operativa implementa una solucion rigurosa para optimizar el recorrido diario de cortes y reconexiones, garantizando que el personal de campo se desplace unicamente por tramos transitables de la red vial local (`dbo.Vias`) y no en linea recta euclidiana ("vuelo de pajaro").

### 5.1 Construccion de la Topologia de Grafo Vial en Memoria

1. **Extraccion de Geometrias:** Se extraen las 578 entidades vectoriales de `dbo.Vias` con su representacion WKT.
2. **Discretizacion y Disolucion de Nodos:** Cada segmento lineal contiene una secuencia de coordenadas $(x_i, y_i)$. Para conectar segmentos contiguos y formar intersecciones viales reales, se aplica un redondeo de precision a 5 decimales geodeticos (aproximadamente $\pm 1.1$ metros en el ecuador), disolviendo nodos coincidentes en una misma clave de vertice de grafo.
3. **Ponderacion de Aristas:** Para cada par de nodos adyacentes $(u, v)$, el costo de la arista $w(u, v)$ se calcula mediante la formula de la distancia del semiverseno (Haversine formula), representando la longitud metrica real del tramo:

$$d = 2 R \arcsin \left( \sqrt{\sin^2\left(\frac{\Delta \phi}{2}\right) + \cos(\phi_1)\cos(\phi_2)\sin^2\left(\frac{\Delta \lambda}{2}\right)} \right)$$

Donde $R = 6,371,000$ metros, $\phi$ es la latitud y $\lambda$ es la longitud en radianes.

### 5.2 Secuenciacion de Puntos (Problema del Viajante TSP - Heuristica Vecino Mas Cercano)

Dado el punto de partida seleccionado por el operador en el mapa $P_0$ y el conjunto de $K$ codigos fijos a intervenir $\{C_1, C_2, \dots, C_K\}$:
1. Se determina el codigo fijo no visitado $C^*$ que minimiza la distancia geodesica al ultimo punto visitado.
2. Se incorpora $C^*$ al orden secuencial de visita $(1, 2, \dots, K)$.
3. Se repite el procedimiento iterativamente hasta agotar los $K$ puntos.

### 5.3 Calculo de la Polilinea Vial Continua con Dijkstra

Para conectar secuencialmente la ruta $P_0 \rightarrow C_1^* \rightarrow C_2^* \rightarrow \dots \rightarrow C_K^*$:
1. Se proyecta cada punto $C_i^*$ sobre el nodo vial de la red `dbo.Vias` mas proximo.
2. Se ejecuta el algoritmo clasico de Dijkstra utilizando una cola de prioridad (`PriorityQueue<Nodo, double>`), garantizando una complejidad temporal de $O((V + E) \log V)$, donde $V$ es el numero de intersecciones y $E$ el numero de tramos viales.
3. Se concatenan las coordenadas exactas de la trayectoria vial resultante, conformando la geometria final entregada al mapa en formato GeoJSON/Polyline.

---

## 6. SEGURIDAD Y CONTROL DE ACCESO (AUTENTICACION Y ROLES)

La plataforma aplica un modelo de seguridad multi-nivel:
- **Autenticacion Cookie & Token Bearer:** En la plataforma web se utilizan cookies de sesion criptograficas con flags `HttpOnly` y `SameSite=Strict`. Para la comunicacion con la aplicacion movil, la API expone validaciones por credenciales y tokens de autorizacion.
- **Roles del Sistema:**
  * `Administrador`: Acceso absoluto a Dashboard General, Visor Catastral 3D, Asignacion de Operaciones, Monitoreo de Personal y Auditoria de Datos.
  * `Operador`: Acceso a la visualizacion cartografica, planificacion de rutas de cortes/reconexiones y consulta de avance.
  * `Tecnico de Campo`: Acceso exclusivo desde el cliente movil a sus asignaciones individuales asignadas para la jornada.
- **Validacion Anti-Fraude Geografico:** Al registrar el resultado de un corte u observacion en campo, la aplicacion movil exige obligatoriamente la adquisicion de coordenadas GPS satelitales en el sitio, verificando que la distancia euclidiana entre el dispositivo del operador y el medidor catastral se encuentre dentro de un radio de tolerancia (150 metros), impidiendo reportes falsos desde ubicaciones remotas.

---

## 7. ESPECIFICACION DE REPOSITORIO Y DESPLIEGUE

- **Servidor Web / API:** ASP.NET Core 9.0 con Kestrel Web Server, escuchando en `http://0.0.0.0:5000` (con enlace de red local en `http://192.168.1.10:5000`).
- **Base de Datos:** Microsoft SQL Server 2022 (Instancia local `VisorDatosSIG`).
- **Instalador Movil:** Archivo compilado `VisorDatosSIG_Mobile.apk` para Android 8.0 o superior (API level 26+).
- **Control de Versiones y Entrega:** Repositorio estructurado y compartido de forma oficial para revision y evaluacion del docente Ing. Perez Ferreira Ubaldo al correo institucional `ubaperez@gmail.com`.
