# UNIVERSIDAD AUTONOMA GABRIEL RENE MORENO
## FACULTAD DE CIENCIAS DE LA COMPUTACION Y TELECOMUNICACIONES
### CARRERA DE INGENIERIA EN SISTEMAS / INFORMATICA

---

# MANUAL TECNICO DE ARQUITECTURA Y DISENO DEL SISTEMA
## SISTEMA INTEGRAL SIG: "GeoConsulta / GeoIT Operaciones" (Segunda Parte)
### Gestion Catastral, Planificacion de Rutas Operativas y Monitoreo Geoespacial en Tiempo Real

---

**Materia:** Sistemas de Informacion Geografica (INF442 - DI)  
**Periodo Academico:** II/2026  
**Docente Guia:** Ing. Perez Ferreira Ubaldo  

**Equipo de Desarrollo (Orden Alfabetico Estricto):**
1. **Guzman Justiniano, Nohelia** - Registro: 222049367
2. **Jimenez Duarte, Nils Jonathan** - Registro: 222008741
3. **Lopez Velasquez, Marco Alejandro** - Registro: 222008891
4. **Quispe Tito, Jorge Gabriel** - Registro: 222009527

**Repositorio Virtual Oficial:**
- Repositorio GitHub: https://github.com/marcolop450/Proyecto_SIG.git
- Acceso colaborativo otorgado al docente: `ubaperez@gmail.com`

---

## 1. IDENTIFICACION DEL PROYECTO Y ESPECIFICACION TECNICA

El presente Manual Tecnico documenta el diseno, modelos de datos espaciales y relacionales, y componentes algoritmicos de la Segunda Parte del Proyecto de la materia de Sistemas de Informacion Geografica (INF442 - DI).

### 1.1 Objetivo General
Desarrollar una infraestructura integral compuesta por una Aplicacion Web Administrativa y una Aplicacion Movil de Campo para la gestion de cortes y reconexiones de medidores de agua potable, planificacion de rutas viales mediante el algoritmo de Dijkstra sobre la red local (`dbo.Vias`) y monitoreo geoespacial en tiempo real de cuadrillas operativas.

### 1.2 Entregables Oficiales
1. **Manual Tecnico:** Diagrama de Clases UML, Diagrama de Base de Datos (Modelo Entidad-Relacion) y Arquitectura General del Sistema.
2. **Manual de Usuario:** Guia ilustrada paso a paso de los modulos web y movil.
3. **Programas Fuentes e Instalador APK:** Codigo fuente completo en el repositorio virtual y archivo ejecutable compilado `VisorDatosSIG_Mobile.apk`.

---

## 2. ARQUITECTURA DEL SISTEMA (CLEAN ARCHITECTURE)

La estructura del sistema desacopla las responsabilidades en cuatro capas principales:

```mermaid
flowchart TD
    subgraph Presentacion["Capa de Presentacion"]
        WebMVC["ASP.NET Core 9 MVC & Razor Views"]
        WebAPI["Controlador REST API (/api/*)"]
        MobileApp["Flutter Mobile App (Android APK)"]
    end

    subgraph Aplicacion["Capa de Aplicacion"]
        RoutingService["Dijkstra Routing & Optimization Engine"]
        KpiService["Territorial KPI & Metric Engine"]
        TrackingService["GPS Telemetry & Playback Service"]
        DTOs["Data Transfer Objects (DTOs)"]
    end

    subgraph Dominio["Capa de Dominio"]
        Entities["Entidades: CodigoFijo, Via, Asignacion, DetalleAsignacion, SeguimientoGPS"]
        Rules["Reglas de Validacion Anti-Fraude (GPS Obligatorio < 150m)"]
    end

    subgraph Infraestructura["Capa de Infraestructura y Persistencia"]
        DapperORM["Dapper Micro-ORM (Consultas Espaciales T-SQL)"]
        SQLServer[("Microsoft SQL Server 2022 Spatial (EPSG:4326)")]
    end

    MobileApp -->|HTTP/REST JSON| WebAPI
    WebMVC --> Aplicacion
    WebAPI --> Aplicacion
    Aplicacion --> Dominio
    Infraestructura -.->|Implementa| Aplicacion
    DapperORM --> SQLServer
```

---

## 3. MODELO DE DATOS Y DIAGRAMA ENTIDAD-RELACION (ERD)

La base de datos relacional y geoespacial `VisorDatosSIG` en Microsoft SQL Server 2022 almacena tanto la informacion grafica vectorial como los registros alfanumericos y operativos:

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
        string Nombre "Nombre o denominacion de la calle"
        string TipoVia "Avenida, Calle, Pasaje"
        string Sentido "Doble sentido, Unico"
        decimal Ancho "Ancho promedio en metros"
        geometry Geom "Geometria vectorial LineString/MultiLineString EPSG:4326"
        string WKT "Representacion textual espacial OGC"
    }

    dbo_CodigosFijos {
        int CodFijo PK "Codigo fijo del medidor catastral (6,271 registros)"
        int CodEstado FK "1=Normal, 2=Para Corte, 3=Cortado, 4=Baja Parcial, 5=Baja Total"
        string Titular "Nombre del propietario o abonado"
        string CodMz "Codigo de Manzana"
        string CodLote "Codigo de Lote catastral"
        decimal Latitud "Coordenada latitud WGS 84"
        decimal Longitud "Coordenada longitud WGS 84"
        decimal UltimaLectura "Ultimo consumo registrado en m3"
        decimal SaldoDeuda "Monto acumulado por servicio"
    }

    dbo_Asignaciones {
        int Id PK "Identificador de orden de asignacion"
        string TipoAsignacion "Corte, Reconexion, Lecturacion"
        string UsuarioTecnico "Identificador del personal asignado"
        datetime FechaAsignacion "Fecha y hora del despacho"
        string Estado "Pendiente, EnProceso, Finalizado"
        int TotalPuntos "Cantidad de codigos asignados"
        decimal LatitudPartida "Coordenada origen seleccionada en mapa"
        decimal LongitudPartida "Coordenada origen seleccionada en mapa"
        string GeometriaRutaWKT "Polilinea calculada con Dijkstra sobre vias"
    }

    dbo_DetalleAsignacion {
        int Id PK "Identificador secuencial del detalle"
        int AsignacionId FK "Referencia a la orden padre"
        int CodFijo FK "Codigo fijo a intervenir"
        int OrdenSecuencia "Secuencia de atencion (1..N)"
        string EstadoEjecucion "Pendiente, Ejecutado, Observado"
        datetime FechaEjecucion "Marca temporal de la accion de campo"
        decimal LatitudGPS "Latitud satelital capturada obligatoriamente"
        decimal LongitudGPS "Longitud satelital capturada obligatoriamente"
        decimal LecturaCorte "Lectura del cuadrante del medidor"
        string Observacion "Observacion de campo (casa cerrada, etc.)"
        string FotosEvidencia "JSON con referencias a fotos capturadas"
    }

    dbo_SeguimientoGPS {
        int Id PK "Identificador de reporte de posicion"
        string UsuarioTecnico "Personal monitoreado"
        datetime FechaHora "Marca temporal de telemetria (120s)"
        decimal Latitud "Posicion satelital actual"
        decimal Longitud "Posicion satelital actual"
        decimal VelocidadKmH "Velocidad calculada"
        string Actividad "En desplazamiento, Detenido en corte"
        int OrdenActual "Ultima orden intervenida"
    }

    dbo_ConfiguracionOpe {
        string Clave PK "Identificador de parametro"
        string Valor "Valor del parametro de configuracion"
        string Descripcion "Finalidad tecnica del ajuste"
    }
```

---

## 4. DIAGRAMA DE CLASES UML DEL SISTEMA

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

    IDijkstraRoutingService <|.. DijkstraRoutingService : implements
    ApiController --> IDijkstraRoutingService : utilizes
    Asignacion "1" *-- "*" DetalleAsignacion : contains
    DijkstraRoutingService ..> Asignacion : manages
    DijkstraRoutingService ..> Via : analyzes
    DijkstraRoutingService ..> CodigoFijo : sequences
```

---

## 5. ALGORITMO DE RUTEO ESPACIAL DIJKSTRA SOBRE dbo.Vias

1. **Restriccion de Movimiento:** Las rutas deben circular exclusivamente por la red de calles (`dbo.Vias`), respetando las esquinas y sin atravesar manzanas.
2. **Disolucion de Nodos:** Se unifican vertices a 5 decimales geodeticos ($\pm 1.1$ m), conectando 578 tramos en un grafo de adyacencia.
3. **Ponderacion de Aristas:** Mediante la formula de Haversine:
   $$d = 2 R \arcsin \left( \sqrt{\sin^2\left(\frac{\Delta \phi}{2}\right) + \cos(\phi_1)\cos(\phi_2)\sin^2\left(\frac{\Delta \lambda}{2}\right)} \right)$$
   con $R = 6,371,000$ m.
4. **Secuenciacion TSP (Vecino Mas Cercano):** A partir del punto de partida seleccionado en el mapa, se determina el orden secuencial de atencion (1 al N).
5. **Dijkstra con Cola de Prioridad:** Se ejecuta Dijkstra entre paradas consecutivas con complejidad $O((V + E) \log V)$, generando la polilinea vial continua.

---

## 6. CALIBRACION TERRITORIAL Y KPIS

| Estado Catastral | Codigo Estado | Cantidad Exacta | Porcentaje (%) | Indicador Visual |
| :--- | :---: | :---: | :---: | :--- |
| **Normal** | 1 | 3,828 | 61.04 % | Verde (#4CAF50) |
| **Para Corte** | 2 | 221 | 3.52 % | Naranja (#FF8A00) |
| **Cortado** | 3 | 1,203 | 19.18 % | Rojo (#E53935) |
| **Baja Parcial** | 4 | 475 | 7.57 % | Cafe (#6D4C41) |
| **Baja Total** | 5 | 544 | 8.67 % | Gris Oscuro (#1E242B) |
| **TOTAL REGISTROS** | - | **6,271** | **100.00 %** | Verde Petroleo (#0F6856) |

---

## 7. SEGURIDAD Y VALIDACION ANTI-FRAUDE GEOGRAFICO

Para evitar que los trabajadores reporten incidencias falsas desde ubicaciones remotas (como "casa cerrada" o "perro bravo"), tanto la aplicacion movil (`geolocator`) como el backend (`EjecutarOrdenEnCampoAsync` en `DijkstraRoutingService`) exigen obligatoriamente la adquisicion de coordenadas GPS satelitales en el predio. El servidor valida que la distancia Haversine entre el dispositivo y el medidor registrado no exceda el radio de tolerancia configurado en `dbo.ConfiguracionOpe` (`RadioToleranciaGpsM = 150` metros), rechazando con HTTP 400 cualquier envio fuera de rango.

Los endpoints administrativos (`/api/admin/usuarios`, `/api/admin/roles`, `/api/admin/bitacora`) y de despacho/ejecucion (`/api/asignaciones/guardar`, `/api/ordenes/ejecutar`, `/api/suministros/cambiar-estado`) estan protegidos mediante autorizacion basada en roles (`[Authorize]`).
