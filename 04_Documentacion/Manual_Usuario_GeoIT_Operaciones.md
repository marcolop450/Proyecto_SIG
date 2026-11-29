# UNIVERSIDAD AUTONOMA GABRIEL RENE MORENO
## FACULTAD DE CIENCIAS DE LA COMPUTACION Y TELECOMUNICACIONES
### CARRERA DE INGENIERIA EN SISTEMAS / INFORMATICA

---

# MANUAL DE USUARIO Y GUIA OPERATIVA ILUSTRADA
## SISTEMA INTEGRAL SIG: "GeoConsulta / GeoIT Operaciones" (Segunda Parte)
### Manual Operativo del Visor Catastral Web y de la Aplicacion Movil de Campo

---

**Materia:** Sistemas de Informacion Geografica (INF442 - DI)  
**Periodo Academico:** II/2026  
**Docente Guia:** Ing. Perez Ferreira Ubaldo  

**Equipo de Desarrollo (Orden Alfabetico Estricto):**
1. **Guzman Justiniano, Nohelia** - Registro: 222049367
2. **Jimenez Duarte, Nils Jonathan** - Registro: 222008741
3. **Lopez Velasquez, Marco Alejandro** - Registro: 222008891
4. **Quispe Tito, Jorge Gabriel** - Registro: 222009527

---

## 1. GUIA DE ACCESO Y REQUISITOS DEL SISTEMA

### Direcciones de Enlace:
- **Acceso Local:** [http://localhost:5000](http://localhost:5000)
- **Acceso en Red Local (Dispositivos Moviles / Wi-Fi):** `http://192.168.1.10:5000`
- **Instalador Android Compilado:** Archivo `VisorDatosSIG_Mobile.apk` (167.2 MB)

---

## 2. MODULO I: PLATAFORMA WEB (GEOCONSULTA / GEOIT OPERACIONES)

### 2.1 Pantalla 1.1: Autenticacion (Inicio de Sesion)
- **Ruta:** `/Account/Login`
- **Instrucciones:**
  1. Ingrese el **Usuario** (`admin`, `operador` o `Pedro`).
  2. Ingrese la **Contrasena**.
  3. Presione el boton verde **Ingresar al visor**.
  4. Pie de tarjeta con sello formal: *"Acceso restringido · Solo consulta"*.

### 2.2 Pantalla 1.2: Dashboard General (DashboradGeneral.aspx)
- **Ruta:** `/Dashboard/General` o `/DashboradGeneral.aspx`
- **Instrucciones:**
  - Revise en la cabecera el sello temporal: `Actualizado 15/10/2026 13:15`.
  - Inspeccione las 6 tarjetas de KPIs:
    * Total de codigos: 6,271 (100 %)
    * Normal: 3,828 (61.04 %)
    * Para Corte: 221 (3.52 %)
    * Cortado: 1,203 (19.18 %)
    * Baja Parcial: 475 (7.57 %)
    * Baja Total: 544 (8.67 %)
  - Grafico de Dona: Pase el cursor para ver el porcentaje y detalle por estado.
  - Grafico de Barras: Compare la magnitud absoluta de codigos por condicion de servicio.

### 2.3 Pantalla 1.3: Visor Catastral 3D (Mapa3D.aspx)
- **Ruta:** `/Mapa3D` o `/Mapa3D.aspx`
- **Instrucciones:**
  - **Buscador Rapido:** Ingrese un Codigo Fijo o nombre del titular en el panel izquierdo para localizar y centrar la camara directamente sobre el inmueble.
  - **Alternancia 2D / 3D:** Pulse *Vista 3D* para inclinar la camara a 60 grados con perspectiva axonométrica, o *Vista 2D* para vista cenital.
  - **Manipulacion:** Clic derecho y arrastrar para inclinar y rotar azimutalmente. Clic izquierdo para desplazar y rueda para zoom.
  - **Selector de Mapa de Fondo:** Elija *OpenStreetMap*, *Google Maps (Calles / Hibrido)* o *Sin fondo* para desplegar un lienzo gris claro tecnico neutro donde resaltan unicamente las geometrias vectoriales.
  - **Capas Vectoriales:** Checkboxes independientes para Manzanas (salmon `#F87171`), Lotes (naranja `#FBBF24`), Vias (`#475569`), Dimensiones y superficie (etiquetas de lotes) y Codigos Fijos clasificados por estado.

### 2.4 Pantalla 1.4: Asignacion de Cortes (AsigCortes.aspx)
- **Ruta:** `/Asignaciones/Cortes` o `/AsigCortes.aspx`
- **Instrucciones:**
  1. Seleccione al trabajador en el desplegable *Usuario cortador* (ejemplo: Marco Alejandro o Pedro). El badge amarillo reflejara los pendientes actuales.
  2. En el mapa Leaflet, haga clic sobre la ubicacion de partida para fijar el marcador azul de origen.
  3. Indique la *Cantidad de codigos adicionales* (ejemplo: 10).
  4. Presione **Calcular ruta optima**.
  5. El motor de Dijkstra calculara el trayecto mas corto sobre `dbo.Vias`, trazando la polilinea azul sobre las calles y numerando los puntos del 1 al N.
  6. Presione **Guardar asignacion** para despachar la ruta a la base de datos y al dispositivo movil del tecnico.

### 2.5 Pantalla 1.5: Asignacion de Reconexiones (AsigReconexion.aspx)
- **Ruta:** `/Asignaciones/Reconexiones` o `/AsigReconexion.aspx`
- **Instrucciones:**
  - Especializado para codigos en estado *Cortado*.
  - Acumula cortes pendientes con nuevos requerimientos (ejemplo: 4 pendientes + 10 adicionales = 14 puntos continuos sobre `dbo.Vias` a velocidad 20 con trazo violeta).

### 2.6 Pantalla 1.6: Monitoreo de Personal (MonitoreoPersonal.aspx)
- **Ruta:** `/Monitoreo/Personal` o `/MonitoreoPersonal.aspx`
- **Instrucciones:**
  1. Filtre por Fecha (`26/09/2026`), Trabajador (`Pedro`) y Actividad (`Corte`) y presione **Actualizar**.
  2. Resumen lateral: 1 recorrido, 21 posiciones, 2,584 metros sobre `dbo.Vias`.
  3. En el mapa vera la trayectoria vial con circulos naranjas en las paradas de corte y un marcador verde dinamico para el vehiculo.
  4. **Reproductor Multimedia (Playback Inferior):**
     - Boton Play/Pausa e Reiniciar.
     - Slider interactivo para avanzar o retroceder en la jornada.
     - Selector de velocidad (1x a 4x) y pausa de 3s en paradas.
     - Indicador interactivo que describe la accion en tiempo real (*7/48 · Detenido en Corte 95*, *14/48 · En recorrido hacia Corte 97*).

---

## 3. MODULO II: APLICACION MOVIL (GEOIT OPERACIONES)

### 3.1 Pantalla 2.1: Login Movil
- Ingrese su usuario y contrasena asignados (ejemplo: `Pedro`) y presione **INICIAR SESION**.

### 3.2 Pantalla 2.2: Bandeja de Ordenes Pendientes (Cortes y Reconexiones)
- Presenta el selector superior para alternar entre **Cortes** y **Reconexiones** asignadas al tecnico activo.
- Presione el boton **INICIAR RECORRIDO** para activar el servicio de rastreo GPS real del dispositivo en segundo plano (emision cada 120 segundos).
- Toque la tarjeta de la orden a intervenir (ordenadas en secuencia optima #1, #2, ... #N).

### 3.3 Pantalla 2.3: Formulario de Ejecucion de Orden en Campo
- **Datos del Abonado:** Visualiza el nombre, codigo fijo, coordenadas de destino y distancia en metros desde la ubicacion actual.
- **Boton NAVEGAR:** Abre directamente Google Maps en el telefono para guiar el vehiculo hasta el predio con indicaciones giro a giro.
- **Boton OBTENER GPS:** Adquiere la lectura real del sensor GPS del dispositivo y calcula la distancia al destino. **Paso obligatorio anti-fraude:** tanto la app como el servidor validan que la distancia al medidor no exceda los 150 metros.
- **Lectura y Resultado:** Ingrese la lectura actual y seleccione *Cortado* / *Reconectado* u *Observado* (para motivos justificados como casa cerrada o perro bravo).
- **Evidencia Fotografica:** Abre la camara real del telefono para capturar hasta 3 fotografias del medidor y precinto.
- **Finalizacion:** Presione **GUARDAR RESULTADO** para registrar la ejecucion y retornar a la bandeja.
