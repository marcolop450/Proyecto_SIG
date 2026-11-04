# UNIVERSIDAD AUTONOMA GABRIEL RENE MORENO
## FACULTAD DE CIENCIAS DE LA COMPUTACION Y TELECOMUNICACIONES
### CARRERA DE INGENIERIA EN SISTEMAS / INFORMATICA

---

# MANUAL DE USUARIO Y GUIA OPERATIVA
## SISTEMA INTEGRAL SIG: "GeoConsulta / GeoIT Operaciones"
### Manual Operativo del Visor Catastral Web y de la Aplicacion Movil de Campo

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

## 1. INTRODUCCION Y GUIA DE INSTALACION RAPIDA

El presente manual describe paso a paso la operacion de la plataforma integral **GeoConsulta / GeoIT Operaciones**, destinada a la administracion catastral, ruteo inteligente sobre vias reales y ejecucion de ordenes de corte y reconexion de medidores en campo.

### 1.1 Requisitos de la Plataforma Web
- **Navegador Recomendado:** Google Chrome 120+, Microsoft Edge 120+ o Firefox 120+ con soporte para WebGL 2.0 acelerado por hardware.
- **Resolucion de Pantalla:** Minimo recomendado 1366 x 768 pixeles (Optimo 1920 x 1080).
- **Acceso Web:** `http://localhost:5000` o la IP del servidor asignada en la red local (`http://192.168.1.10:5000`).

### 1.2 Requisitos de la Aplicacion Movil
- **Dispositivo:** Smartphone o Tablet con sistema operativo Android 8.0 (Oreo) o superior.
- **Hardware Requerido:** Receptor GPS / GNSS integrado de alta precision, conexion de datos o Wi-Fi y camara fotográfica integrada.
- **Instalacion:** Instalar el archivo `VisorDatosSIG_Mobile.apk` provisto en el repositorio entregado al docente. Conceder los permisos de Ubicacion en tiempo real (GPS) y Camara.

---

## 2. MODULO I: APLICACION WEB (GEOCONSULTA / GEOIT OPERACIONES)

### Pantalla 1.1: Autenticacion (Inicio de Sesion)
- **Ruta de Acceso:** `/Account/Login`
- **Elementos de la Pantalla:**
  1. **Cabecera Institucional:** Icono de cuadricula verde de alta precision junto al titulo **GeoConsulta (Visor Catastral)**.
  2. **Tarjeta de Acceso:** Mensaje "Bienvenido" y subtitulo explicativo "Ingrese sus credenciales para consultar la informacion territorial".
  3. **Campos de Entrada:** Campo "Usuario" (ejemplo: `admin`, `operador` o `tecnico`) y campo "Contrasena" con mascara de proteccion.
  4. **Boton de Accion Primario:** Boton verde ancho "Ingresar al visor".
  5. **Pie de Tarjeta:** Indicador formal de seguridad "Acceso restringido · Solo consulta".

### Pantalla 1.2: Dashboard General (DashboradGeneral.aspx / /Dashboard/General)
- **Finalidad:** Ofrece una vista consolidada de los 6,271 registros catastrales y su clasificacion legal y operativa.
- **Encabezado:** "RESUMEN ESTADISTICO - Dashboard General", acompanado por el subtitulo "Cantidad y porcentaje de codigos fijos por estado hasta la fecha" y la etiqueta de sincronizacion "Actualizado 15/10/2026 13:15".
- **Fila de 6 Indicadores Clave de Desempeno (KPIs):**
  1. **Total de codigos fijos:** 6,271 medidores (100 % del padron catastral), en tarjeta destacada con acento verde petroleo oscuro (#0F6856).
  2. **Normal:** 3,828 codigos (61.04 % del total), con indicador verde (#4CAF50). Representa clientes con suministro regular y cuentas al dia.
  3. **Para Corte:** 221 codigos (3.52 % del total), con indicador naranja (#FF8A00). Representa clientes con orden de suspension de servicio emitida por mora acumulada.
  4. **Cortado:** 1,203 codigos (19.18 % del total), con indicador rojo (#E53935). Medidores intervenidos con servicio interrumpido fisicamente.
  5. **Baja Parcial:** 475 codigos (7.57 % del total), con indicador cafe (#6D4C41). Predios con restriccion temporal de suministro.
  6. **Baja Total:** 544 codigos (8.67 % del total), con indicador gris oscuro (#1E242B). Predios retirados o inactivos definitivamente.
- **Graficos Estadisticos:**
  - **Distribucion porcentual (Grafico de Dona):** Muestra visualmente las 5 categorias con el total "6,271 Codigos" centrado en el nucleo y una leyenda porcentual lateral.
  - **Cantidad por estado (Grafico de Barras Horizontales):** Permite comparar las magnitudes absolutas de cada condicion de servicio.

### Pantalla 1.3: Visor Catastral 3D (Mapa3D.aspx / /Mapa3D)
- **Finalidad:** Exploracion tridimensional del espacio geografico, manzanas, lotes, vias y ubicacion exacta de medidores.
- **Panel de Control Lateral (Izquierdo):**
  - **Instruccion de Navegacion WebGL:** "Arrastre con el boton derecho para inclinar y rotar. Use la rueda para acercar o alejar."
  - **Selector de Modo de Camara:** Botones "Vista 2D" (inclinacion 0 grados) y "Vista 3D" (inclinacion 60 grados con perspectiva axonométrica).
  - **Selector de Mapa de Fondo:**
    * *OpenStreetMap:* Despliega cartografia global, relieve, calles y cuerpos de agua (ej. Embalse El Guapomo).
    * *Sin Fondo:* Oculta la cartografia base para desplegar un lienzo gris claro tecnico (#EAEAEA) donde resaltan unicamente las capas vectoriales del proyecto.
  - **Filtro de Estado de Codigos Fijos:** Permite aislar en el mapa codigos en estado Normal, Para Corte, Cortado, Baja Parcial o Baja Total.
  - **Control de Capas Vectoriales (Checkboxes independientes):**
    * *Codigos fijos:* Puntos georreferenciados clasificados por color segun estado.
    * *Manzanas (plano):* Poligonos de amanzanamiento en tono salmon rosado (#F87171).
    * *Lotes (plano):* Poligonos prediales en tono naranja claro (#FBBF24).
    * *Vias:* Trazado de la red vial en tono gris azulado (#475569).
    * *Dimensiones y superficie:* Etiquetas y cotas de superficie en tono morado (#8B5CF6).
  - **Botones de Orientacion Rapida:** "Vista inclinada" y "Vista superior".
- **Lienzo Cartografico Central:**
  - Control de navegacion (Zoom +, Zoom -, Brujula interactiva).
  - Escala metrica dinamica (300 m) y nivel de elevacion.
  - Atribucion tecnica al pie: "MapLibre GL JS · Fondo OpenStreetMap · WGS 84 / EPSG:4326 · Solo consulta".

### Pantalla 1.4: Planificacion Operativa - Asignacion de Cortes (AsigCortes.aspx / /Asignaciones/Cortes)
- **Procedimiento de Asignacion de Ruta Optima:**
  1. Seleccionar el usuario cortador en el desplegable (ejemplo: Marco Alejandro o Pedro). El sistema actualizara el badge amarillo con los "Pendientes actuales".
  2. En el mapa interactivo Leaflet de la derecha, hacer clic sobre la ubicacion fisica donde el tecnico iniciara la jornada. El sistema colocara un marcador azul y capturara las coordenadas en la tarjeta "Punto de partida".
  3. Indicar la "Cantidad de codigos adicionales" que se desea asignar (por ejemplo: 10).
  4. Presionar el boton **Calcular ruta optima**.
  5. El motor de ruteo calculara la secuencia optima utilizando el algoritmo de Dijkstra sobre la tabla de vias reales (`dbo.Vias`), dibujando la polilinea azul que sigue las calles y enumerando los marcadores circulares del 1 al N.
  6. El sistema confirmara el calculo con el mensaje: "Ruta calculada con red local dbo.Vias / Dijkstra. Revise el orden antes de guardar."
  7. Revisar en la lista lateral inferior el orden detallado de visita (#1 · 6107 - RIVERO SOLETO FEDERICO, #2 · 1910 - ZEBALLOS JUSTINIANO JULIA ELVY, etc.).
  8. Presionar el boton **Guardar asignacion** para despachar la carga de trabajo a la base de datos central.

### Pantalla 1.5: Planificacion Operativa - Asignacion de Reconexion (AsigReconexion.aspx / /Asignaciones/Reconexiones)
- **Procedimiento:**
  - Similar al modulo de cortes, pero operando unicamente sobre abonados en estado "Cortado" que regularizaron sus pagos.
  - Al seleccionar al reconectador (ej. Pedro), se visualizan los cortes previos pendientes (ej. 4 pendientes) mas los nuevos solicitados (ej. 10 adicionales), calculando una ruta acumulada continua de 14 puntos sobre `dbo.Vias` con parametro de velocidad vial.

### Pantalla 1.6: Control Operativo - Monitoreo de Personal (MonitoreoPersonal.aspx / /Monitoreo/Personal)
- **Barra de Filtrado Superior:** Permite filtrar por Fecha (ej. 26/09/2026), Trabajador (ej. Pedro) y Actividad (Corte o Reconexion), con boton "Actualizar".
- **Panel Informativo Izquierdo:** Resume la jornada: "1 recorridos · 21 posiciones · Fecha consultada: 2026-09-26 · Actualizacion automatica: 120 s · 2584 m por dbo.Vias". Muestra la ficha del tecnico con su ultima marca horaria reportada.
- **Lienzo del Recorrido:**
  - Traza la trayectoria historica seguida sobre las calles.
  - Marca con circulos naranjas los puntos de parada donde se ejecuto un corte.
  - Despliega un marcador circular verde en movimiento continuo que representa la ubicacion del vehiculo del tecnico.
- **Barra de Reproduccion (Playback):**
  - Boton Reiniciar, Boton Reproducir / Pausar.
  - Barra de progreso (slider interactivo para arrastrar a cualquier punto del tiempo).
  - Control de velocidad (1x, 2x, 4x) y tiempo de pausa en paradas (3 segundos).
  - Indicador de estado dinamico contextual en tiempo real:
    * "7/48 · Detenido en Corte 95"
    * "14/48 · En recorrido hacia Corte 97"
    * "27/48 · En recorrido hacia Corte 99"

---

## 3. MODULO II: APLICACION MOVIL (GEOIT OPERACIONES - OPERACIONES MOVILES)

### Pantalla 2.1: Login Movil
- **Identidad:** Logotipo verde centrado con la leyenda "GeoIT Operaciones" y subtitulo "Operaciones moviles".
- **Autenticacion:** El tecnico ingresa su usuario y contrasena asignados.
- **Acceso:** Presionar "INICIAR SESION". El sistema valida las credenciales y carga directamente la bandeja de trabajo.

### Pantalla 2.2: Bandeja de Cortes Pendientes
- **Encabezado:** Titulo "Cortes pendientes", nombre del tecnico activo (ej. Pedro) y boton "Cerrar sesion".
- **Resumen:** Indicador destacado que notifica la carga asignada: "9 cortes asignados".
- **Boton de Inicio de Ruta:** Boton primario "INICIAR RECORRIDO". Al pulsarlo, el servicio en segundo plano comienza a emitir la telemetria GPS cada 120 segundos hacia la base de datos central.
- **Lista de Ordenes Asignadas:** Tarjetas de trabajo numeradas ordenadas segun la secuencia calculada por el algoritmo de ruteo (#1, #2, ... #9). Cada tarjeta exhibe el nombre del abonado, codigo fijo, direccion catastral (Manzana / Lote) y saldo adeudado.
- **Accion:** Al pulsar sobre una tarjeta pendiente, se abre el formulario de ejecucion en campo.

### Pantalla 2.3: Formulario de Ejecucion de Orden en Campo
- **Cabecera:** "Orden 1", nombre del abonado (ej. ESPINOZA ETANISLAO) y Codigo Fijo (ej. 1702).
- **Control de Coordenadas:**
  - Muestra las coordenadas de destino registradas en el catastro vs las coordenadas actuales del dispositivo.
  - **Boton "OBTENER GPS":** Captura con precision satelital la ubicacion real del operador. Es un requisito obligatorio para desbloquear el registro de novedades (control anti-fraude).
  - **Boton "NAVEGAR":** Abre la aplicacion de navegacion externa (Google Maps) con las coordenadas de destino precargadas para guiar el vehiculo hasta la puerta del inmueble.
- **Ingreso de Datos de Campo:**
  - Campo numerico "Lectura de medidor (m3)".
  - Selector radial de resultado: "Cortado" u "Observado" (para casos como casa cerrada, perro bravo o medidor inaccesible).
  - Campo textual "Observacion de campo".
  - **Evidencia Fotografica:** Boton para capturar hasta 3 fotografias del medidor y del precinto de corte con previsualizacion en miniatura (contador 0/3).
- **Finalizacion:** Presionar el boton verde "GUARDAR RESULTADO DEL CORTE". El sistema valida la proximidad GPS, actualiza la orden a estado "Ejecutado", sincroniza los datos con el servidor central y regresa a la bandeja de trabajo.
