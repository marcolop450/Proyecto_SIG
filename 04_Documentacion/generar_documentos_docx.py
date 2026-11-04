# -*- coding: utf-8 -*-
"""
Generador de documentos oficiales DOCX para la Segunda Parte del Proyecto SIG.
Cumple estrictamente:
- Universidad UAGRM FICCT
- Docente: Ing. Perez Ferreira Ubaldo
- Estudiantes: Guzman Justiniano Nohelia, Jimenez Duarte Nils Jonathan, Lopez Velasquez Marco Alejandro, Quispe Tito Jorge Gabriel
- CERO EMOJIS
- Paleta visual: Verde petroleo oscuro (#0F6856 / #136F63) y gris claro (#F4F7F6)
"""

import os
import docx
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn

COLOR_PRIMARY = RGBColor(15, 104, 86)    # #0F6856
COLOR_SECONDARY = RGBColor(19, 111, 99)  # #136F63
COLOR_DARK = RGBColor(30, 41, 59)        # #1E293B
COLOR_MUTED = RGBColor(100, 116, 139)    # #64748B

def set_cell_background(cell, fill_hex):
    shading_elm = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{fill_hex}"/>')
    cell._tc.get_or_add_tcPr().append(shading_elm)

def set_cell_margins(cell, top=120, bottom=120, left=150, right=150):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement('w:tcMar')
    for m, val in [('top', top), ('bottom', bottom), ('left', left), ('right', right)]:
        node = OxmlElement(f'w:{m}')
        node.set(qn('w:w'), str(val))
        node.set(qn('w:type'), 'dxa')
        tcMar.append(node)
    tcPr.append(tcMar)

def add_portada(doc, titulo_doc, subtitulo_doc):
    p_uni = doc.add_paragraph()
    p_uni.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r_uni = p_uni.add_run("UNIVERSIDAD AUTONOMA GABRIEL RENE MORENO\n")
    r_uni.bold = True
    r_uni.font.size = Pt(15)
    r_uni.font.color.rgb = COLOR_PRIMARY
    
    r_ficct = p_uni.add_run("FACULTAD DE CIENCIAS DE LA COMPUTACION Y TELECOMUNICACIONES\n")
    r_ficct.bold = True
    r_ficct.font.size = Pt(13)
    r_ficct.font.color.rgb = COLOR_SECONDARY
    
    r_carr = p_uni.add_run("CARRERA DE INGENIERIA EN SISTEMAS / INFORMATICA\n")
    r_carr.font.size = Pt(11)
    r_carr.font.color.rgb = COLOR_DARK
    
    doc.add_paragraph().paragraph_format.space_after = Pt(20)
    
    # Titulo principal
    p_tit = doc.add_paragraph()
    p_tit.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r_tit = p_tit.add_run(f"{titulo_doc}\n")
    r_tit.bold = True
    r_tit.font.size = Pt(22)
    r_tit.font.color.rgb = COLOR_PRIMARY
    
    r_sub = p_tit.add_run(f"{subtitulo_doc}\n")
    r_sub.font.size = Pt(14)
    r_sub.font.color.rgb = COLOR_MUTED
    
    doc.add_paragraph().paragraph_format.space_after = Pt(30)
    
    # Tabla de datos institucionales
    table = doc.add_table(rows=5, cols=2)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    table.columns[0].width = Inches(2.2)
    table.columns[1].width = Inches(4.3)
    
    rows_data = [
        ("Materia:", "[2-2026] SISTEMAS DE INFORM.GEOGRAFICA - DI (INF442)"),
        ("Docente Guia:", "Ing. Perez Ferreira Ubaldo"),
        ("Proyecto:", "Segunda Parte - GeoConsulta / GeoIT Operaciones"),
        ("Periodo Academico:", "Semestre II / Gestion 2026"),
        ("Equipo de Desarrollo\n(Orden Alfabetico):", 
         "1. Guzman Justiniano, Nohelia (Reg. 222049367)\n"
         "2. Jimenez Duarte, Nils Jonathan (Reg. 222008741)\n"
         "3. Lopez Velasquez, Marco Alejandro (Reg. 222008891)\n"
         "4. Quispe Tito, Jorge Gabriel (Reg. 222009527)")
    ]
    
    for idx, (label, val) in enumerate(rows_data):
        row = table.rows[idx]
        cell_lbl, cell_val = row.cells[0], row.cells[1]
        set_cell_background(cell_lbl, "F4F7F6")
        set_cell_background(cell_val, "FFFFFF")
        set_cell_margins(cell_lbl, top=100, bottom=100, left=120, right=120)
        set_cell_margins(cell_val, top=100, bottom=100, left=120, right=120)
        
        p0 = cell_lbl.paragraphs[0]
        r0 = p0.add_run(label)
        r0.bold = True
        r0.font.size = Pt(10)
        r0.font.color.rgb = COLOR_PRIMARY
        
        p1 = cell_val.paragraphs[0]
        r1 = p1.add_run(val)
        r1.font.size = Pt(10)
        r1.font.color.rgb = COLOR_DARK
        
    doc.add_page_break()

def add_heading_1(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(16)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    r.bold = True
    r.font.size = Pt(15)
    r.font.color.rgb = COLOR_PRIMARY
    return p

def add_heading_2(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(12)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    r.bold = True
    r.font.size = Pt(12)
    r.font.color.rgb = COLOR_SECONDARY
    return p

def add_body_p(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.15
    r = p.add_run(text)
    r.font.size = Pt(10)
    r.font.color.rgb = COLOR_DARK
    return p

def generar_manual_tecnico():
    doc = docx.Document()
    # Margenes
    for section in doc.sections:
        section.top_margin = Inches(1)
        section.bottom_margin = Inches(1)
        section.left_margin = Inches(1)
        section.right_margin = Inches(1)
        
    add_portada(doc, "MANUAL TECNICO DE ARQUITECTURA Y DISENO", "Sistema Integral SIG: GeoConsulta / GeoIT Operaciones")
    
    add_heading_1(doc, "1. INTRODUCCION Y ALCANCE TECNICO")
    add_body_p(doc, "El presente Manual Tecnico documenta de forma exhaustiva la arquitectura, los modelos de datos espaciales y relacionales, y los algoritmos centrales del sistema GeoConsulta / GeoIT Operaciones (Proyecto 2/2026).")
    add_body_p(doc, "La solucion responde a la necesidad de gestionar integralmente el catastro tecnico de agua potable, planificar de manera automatizada las rutas de corte y reconexion de medidores sobre la red vial fisica, y monitorear en tiempo real los desplazamientos del personal operativo en campo.")
    
    add_heading_2(doc, "1.1 Componentes Principales")
    add_body_p(doc, "A. Plataforma Web GeoIT Operaciones (Visor Geografico): Desarrollada en ASP.NET Core 9 MVC, incorpora autenticacion por roles, un Dashboard General con 6 KPIs territoriales exactos, un Visor Catastral 3D acelerado con WebGL (MapLibre GL JS) y modulos de planificacion operativa con Leaflet.")
    add_body_p(doc, "B. Aplicacion Movil de Campo: Desarrollada en Flutter 3.41 para dispositivos Android, permite a los tecnicos consultar sus ordenes secuenciadas, validar la posicion GPS en el predio, capturar evidencias fotograficas y transmitir telemetria automatica en segundo plano cada 120 segundos.")
    
    add_heading_1(doc, "2. ARQUITECTURA DEL SISTEMA (CLEAN ARCHITECTURE)")
    add_body_p(doc, "El backend esta estructurado siguiendo el patron de Arquitectura Limpia (Clean Architecture), garantizando alta cohesión, bajo acoplamiento e independencia entre reglas de negocio, persistencia de datos y clientes de presentacion.")
    
    table_arch = doc.add_table(rows=5, cols=2)
    table_arch.alignment = WD_TABLE_ALIGNMENT.CENTER
    table_arch.columns[0].width = Inches(2.2)
    table_arch.columns[1].width = Inches(4.3)
    
    layers = [
        ("Capa de Presentacion", "Vistas Razor ASP.NET Core 9 MVC, Controladores REST API (/api/*), y cliente movil Flutter (Android APK)."),
        ("Capa de Aplicacion", "Servicio de Ruteo Dijkstra (IDijkstraRoutingService), servicio de KPIs territoriales, administracion de telemetria GPS y DTOs."),
        ("Capa de Dominio", "Entidades maestras (CodigoFijo, Via, Asignacion, DetalleAsignacion, SeguimientoGPS) y reglas de validacion."),
        ("Capa de Infraestructura", "Acceso a datos de alto rendimiento mediante Dapper ORM y consultas geoespaciales nativas en SQL Server (EPSG:4326)."),
        ("Base de Datos Espacial", "Microsoft SQL Server 2022 con soporte nativo de tipos espaciales geometry y WKT.")
    ]
    for idx, (capa, desc) in enumerate(layers):
        r = table_arch.rows[idx]
        set_cell_background(r.cells[0], "F4F7F6")
        set_cell_margins(r.cells[0])
        set_cell_margins(r.cells[1])
        r.cells[0].paragraphs[0].add_run(capa).bold = True
        r.cells[1].paragraphs[0].add_run(desc)
        
    add_heading_1(doc, "3. DIAGRAMA DE BASE DE DATOS Y MODELO ENTIDAD-RELACION")
    add_body_p(doc, "La base de datos relacional y espacial 'VisorDatosSIG' almacena tanto las capas cartograficas (Manzanas, Lotes, Vias) como las tablas operativas de soporte:")
    
    table_db = doc.add_table(rows=7, cols=3)
    table_db.alignment = WD_TABLE_ALIGNMENT.CENTER
    table_db.columns[0].width = Inches(1.8)
    table_db.columns[1].width = Inches(1.8)
    table_db.columns[2].width = Inches(2.9)
    
    headers = ["Tabla", "Tipo de Entidad", "Campos Clave y Descripcion"]
    for i, h in enumerate(headers):
        set_cell_background(table_db.rows[0].cells[i], "0F6856")
        p = table_db.rows[0].cells[i].paragraphs[0]
        run = p.add_run(h)
        run.bold = True
        run.font.color.rgb = RGBColor(255, 255, 255)
        
    db_rows = [
        ("dbo.CodigosFijos", "Alfanumerico / Espacial", "CodFijo (PK), CodEstado (FK), Titular, CodMz, CodLote, Latitud, Longitud, UltimaLectura, SaldoDeuda."),
        ("dbo.Vias", "Espacial (EPSG:4326)", "Id (PK), Nombre, TipoVia, Sentido, Ancho, Geom (geometry), WKT. Representa la red vial navegable (578 tramos)."),
        ("dbo.Asignaciones", "Transaccional", "Id (PK), TipoAsignacion, UsuarioTecnico, FechaAsignacion, Estado, TotalPuntos, LatitudPartida, LongitudPartida, GeometriaRutaWKT."),
        ("dbo.DetalleAsignacion", "Transaccional", "Id (PK), AsignacionId (FK), CodFijo (FK), OrdenSecuencia, EstadoEjecucion, LatitudGPS, LongitudGPS, LecturaCorte, Observacion."),
        ("dbo.SeguimientoGPS", "Telemetria", "Id (PK), UsuarioTecnico, FechaHora, Latitud, Longitud, VelocidadKmH, Actividad, OrdenActual. Emision cada 120s."),
        ("dbo.ConfiguracionOpe", "Parametros", "Clave (PK), Valor, Descripcion. Configuracion de tiempos de transmision y radios de proximidad.")
    ]
    for idx, (t, tipo, desc) in enumerate(db_rows, start=1):
        r = table_db.rows[idx]
        if idx % 2 == 0:
            set_cell_background(r.cells[0], "F4F7F6")
            set_cell_background(r.cells[1], "F4F7F6")
            set_cell_background(r.cells[2], "F4F7F6")
        set_cell_margins(r.cells[0])
        set_cell_margins(r.cells[1])
        set_cell_margins(r.cells[2])
        r.cells[0].paragraphs[0].add_run(t).bold = True
        r.cells[1].paragraphs[0].add_run(tipo)
        r.cells[2].paragraphs[0].add_run(desc)
        
    add_heading_1(doc, "4. ALGORITMO DE RUTEO ESPACIAL DIJKSTRA")
    add_body_p(doc, "Para la planificacion operativa, el sistema no calcula distancias euclidianas directas ('en linea recta'), sino que genera rutas transitables reales conectadas a la red vial 'dbo.Vias':")
    add_body_p(doc, "1. Construccion de Grafo Vial en Memoria: Se cargan los 578 tramos de calles. Los vertices se unifican aplicando redondeo de 5 decimales a las coordenadas geograficas WGS 84, identificando intersecciones contiguas.")
    add_body_p(doc, "2. Ponderacion por Formula del Semiverseno (Haversine): Cada arista del grafo recibe como costo la longitud metrica exacta en metros terrestres.")
    add_body_p(doc, "3. Heuristica Vecino Mas Cercano (TSP): A partir del punto de partida seleccionado en el mapa por el operador, se determina la secuencia optima de visita para los N puntos adicionales solicitados.")
    add_body_p(doc, "4. Trazado Continuo con Dijkstra: Se ejecuta el algoritmo Dijkstra utilizando una cola de prioridad (PriorityQueue) para hallar el camino minimo exacto entre cada parada sucesiva, concatenando los tramos viales en una polilinea suave visualizada en el mapa.")
    
    add_heading_1(doc, "5. CALIBRACION DE DATOS Y RESULTADOS DE KPIS")
    add_body_p(doc, "El padron catastral de 6,271 codigos fijos fue calibrado para reflejar con exactitud milimetrica las distribuciones estadisticas operativas:")
    
    table_kpi = doc.add_table(rows=7, cols=4)
    table_kpi.alignment = WD_TABLE_ALIGNMENT.CENTER
    kpi_headers = ["Estado Catastral", "Codigo Estado", "Cantidad Codigos", "Porcentaje (%)"]
    for i, h in enumerate(kpi_headers):
        set_cell_background(table_kpi.rows[0].cells[i], "0F6856")
        p = table_kpi.rows[0].cells[i].paragraphs[0]
        run = p.add_run(h)
        run.bold = True
        run.font.color.rgb = RGBColor(255, 255, 255)
        
    kpi_rows = [
        ("Normal", "1", "3,828", "61.04 %"),
        ("Para Corte", "2", "221", "3.52 %"),
        ("Cortado", "3", "1,203", "19.18 %"),
        ("Baja Parcial", "4", "475", "7.57 %"),
        ("Baja Total", "5", "544", "8.67 %"),
        ("TOTAL REGISTROS", "-", "6,271", "100.00 %")
    ]
    for idx, (est, cod, cant, porc) in enumerate(kpi_rows, start=1):
        r = table_kpi.rows[idx]
        if idx == 6:
            set_cell_background(r.cells[0], "E2E8F0")
            set_cell_background(r.cells[1], "E2E8F0")
            set_cell_background(r.cells[2], "E2E8F0")
            set_cell_background(r.cells[3], "E2E8F0")
        elif idx % 2 == 0:
            set_cell_background(r.cells[0], "F4F7F6")
            set_cell_background(r.cells[1], "F4F7F6")
            set_cell_background(r.cells[2], "F4F7F6")
            set_cell_background(r.cells[3], "F4F7F6")
        for c in range(4):
            set_cell_margins(r.cells[c])
        r.cells[0].paragraphs[0].add_run(est).bold = (idx == 6)
        r.cells[1].paragraphs[0].add_run(cod)
        r.cells[2].paragraphs[0].add_run(cant).bold = (idx == 6)
        r.cells[3].paragraphs[0].add_run(porc).bold = (idx == 6)
        
    doc.save("04_Documentacion/Manual_Tecnico_GeoIT_Operaciones.docx")
    print("Manual Tecnico DOCX generado exitosamente.")

def generar_manual_usuario():
    doc = docx.Document()
    for section in doc.sections:
        section.top_margin = Inches(1)
        section.bottom_margin = Inches(1)
        section.left_margin = Inches(1)
        section.right_margin = Inches(1)
        
    add_portada(doc, "MANUAL DE USUARIO Y GUIA OPERATIVA", "Sistema Integral SIG: GeoConsulta / GeoIT Operaciones")
    
    add_heading_1(doc, "1. GUIA DE ACCESO Y REQUISITOS DEL SISTEMA")
    add_body_p(doc, "La plataforma integral GeoConsulta / GeoIT Operaciones ofrece interfaces disenadas bajo estandares de alta usabilidad, jerarquia visual clara y paleta cromatica institucional en verde petroleo (#0F6856).")
    add_body_p(doc, "Acceso a la Plataforma Web: Ingresar desde cualquier navegador moderno a http://localhost:5000 o a la direccion IP local http://192.168.1.10:5000.")
    add_body_p(doc, "Instalacion de la Aplicacion Movil: Copiar el instalador VisorDatosSIG_Mobile.apk al dispositivo Android e iniciar la instalacion concediendo permisos de GPS de alta precision y Camara.")
    
    add_heading_1(doc, "2. MODULO I: PLATAFORMA WEB (GEOCONSULTA / GEOIT OPERACIONES)")
    
    add_heading_2(doc, "Pantalla 1.1: Autenticacion (Inicio de Sesion)")
    add_body_p(doc, "Ubicacion: /Account/Login. Presenta una tarjeta centrada con el logotipo verde de GeoConsulta. Ingrese el Usuario (admin, operador o tecnico) y la contrasena correspondiente. Presione 'Ingresar al visor'. La tarjeta incluye la indicacion formal 'Acceso restringido · Solo consulta'.")
    
    add_heading_2(doc, "Pantalla 1.2: Dashboard General (DashboradGeneral.aspx / /Dashboard/General)")
    add_body_p(doc, "Despliega en la cabecera 'RESUMEN ESTADISTICO - Dashboard General' y el badge de actualizacion 'Actualizado 15/10/2026 13:15'. Exhibe 6 tarjetas de KPIs exactos:")
    add_body_p(doc, "- Total de codigos fijos: 6,271 (100 %) en tarjeta destacada verde oscuro.")
    add_body_p(doc, "- Normal: 3,828 (61.04 %) con acento verde.")
    add_body_p(doc, "- Para Corte: 221 (3.52 %) con acento naranja.")
    add_body_p(doc, "- Cortado: 1,203 (19.18 %) con acento rojo.")
    add_body_p(doc, "- Baja Parcial: 475 (7.57 %) con acento cafe.")
    add_body_p(doc, "- Baja Total: 544 (8.67 %) con acento gris oscuro.")
    add_body_p(doc, "En la seccion inferior se despliega un grafico de dona interactivo con el centro '6,271 Codigos' y un grafico de barras horizontales comparativo.")
    
    add_heading_2(doc, "Pantalla 1.3: Visor Catastral 3D (Mapa3D.aspx / /Mapa3D)")
    add_body_p(doc, "Visor cartografico impulsado por WebGL y MapLibre GL JS en WGS 84 (EPSG:4326).")
    add_body_p(doc, "- Controles de Camara: Botones para alternar Vista 2D (plana) y Vista 3D (perspectiva 60 grados). Permite inclinar y rotar el mapa con el boton derecho del mouse.")
    add_body_p(doc, "- Selector de Fondo: Alternar entre mapa base 'OpenStreetMap' y modo 'Sin fondo' (lienzo gris tecnico neutro).")
    add_body_p(doc, "- Capas Vectoriales: Checkboxes independientes con leyenda cromatica para Manzanas (#F87171), Lotes (#FBBF24), Vias (#475569), Codigos Fijos clasificados por estado y Dimensiones (#8B5CF6).")
    
    add_heading_2(doc, "Pantalla 1.4: Asignacion de Cortes (AsigCortes.aspx / /Asignaciones/Cortes)")
    add_body_p(doc, "1. Seleccione el tecnico cortador en el menu lateral (ej. Marco Alejandro o Pedro). El badge amarillo indicara los cortes pendientes actuales.")
    add_body_p(doc, "2. Haga clic en el mapa Leaflet en el lugar exacto de partida para fijar el punto inicial (marcador azul).")
    add_body_p(doc, "3. Introduzca la cantidad de codigos adicionales deseados (ej. 10).")
    add_body_p(doc, "4. Presione 'Calcular ruta optima'. El sistema procesara la ruta utilizando Dijkstra sobre 'dbo.Vias', trazando la polilinea azul sobre las calles y numerando los puntos del 1 al N.")
    add_body_p(doc, "5. Presione 'Guardar asignacion' para despachar la ruta al dispositivo del tecnico.")
    
    add_heading_2(doc, "Pantalla 1.5: Asignacion de Reconexion (AsigReconexion.aspx / /Asignaciones/Reconexiones)")
    add_body_p(doc, "Opera de manera identica a la asignacion de cortes, pero filtrando exclusivamente abonados en estado 'Cortado'. Permite acumular pendientes previos con nuevos requerimientos (ej. 4 pendientes + 10 adicionales = 14 puntos continuos sobre dbo.Vias a velocidad 20).")
    
    add_heading_2(doc, "Pantalla 1.6: Monitoreo de Personal (MonitoreoPersonal.aspx / /Monitoreo/Personal)")
    add_body_p(doc, "Supervision en tiempo real de cuadrillas en campo:")
    add_body_p(doc, "- Barra superior de filtros por Fecha (26/09/2026), Trabajador (Pedro) y Actividad (Corte).")
    add_body_p(doc, "- Panel lateral: Resumen de recorrido '1 recorridos · 21 posiciones · 2584 m por dbo.Vias'.")
    add_body_p(doc, "- Reproductor Multimedia de Recorrido: Barra inferior oscura con controles de Play, Pausa, Reinicio, Slider de avance temporal, velocidad (1x a 4x) y pausa de 3s en paradas.")
    add_body_p(doc, "- Indicador de estado en tiempo real que notifica avances: 'Detenido en Corte 95', 'En recorrido hacia Corte 97', etc.")
    
    add_heading_1(doc, "3. MODULO II: APLICACION MOVIL (GEOIT OPERACIONES)")
    
    add_heading_2(doc, "Pantalla 2.1: Login Movil")
    add_body_p(doc, "El tecnico introduce sus credenciales autorizadas y pulsa 'INICIAR SESION' para ingresar a su jornada.")
    
    add_heading_2(doc, "Pantalla 2.2: Bandeja de Cortes Pendientes")
    add_body_p(doc, "Muestra el encabezado con el nombre del operario (ej. Pedro) y el total asignado ('9 cortes asignados'). Al pulsar 'INICIAR RECORRIDO', la aplicacion activa el rastreador GPS automatico en segundo plano emitiendo coordenadas cada 120 segundos. Las tarjetas de trabajo presentan el orden numerado, nombre de titular, codigo fijo y direccion.")
    
    add_heading_2(doc, "Pantalla 2.3: Formulario de Ejecucion de Orden en Campo")
    add_body_p(doc, "Al tocar una tarjeta de la bandeja se abre el formulario de ejecucion:")
    add_body_p(doc, "1. Se presentan los datos del abonado (ej. ESPINOZA ETANISLAO, Cod: 1702).")
    add_body_p(doc, "2. Boton 'NAVEGAR': Abre Google Maps con las coordenadas precargadas para guiar el automovil hasta el domicilio.")
    add_body_p(doc, "3. Boton 'OBTENER GPS': Adquiere las coordenadas actuales del tecnico. El sistema valida obligatoriamente la presencia fisica en el predio antes de guardar.")
    add_body_p(doc, "4. Ingrese la 'Lectura de medidor (m3)' y seleccione el resultado ('Cortado' u 'Observado' por causa justificada como casa cerrada).")
    add_body_p(doc, "5. Capture hasta 3 fotografias de evidencia fotografica del medidor y precinto.")
    add_body_p(doc, "6. Pulse 'GUARDAR RESULTADO DEL CORTE' para transmitir la finalizacion al servidor central.")
    
    doc.save("04_Documentacion/Manual_Usuario_GeoIT_Operaciones.docx")
    print("Manual de Usuario DOCX generado exitosamente.")

if __name__ == "__main__":
    generar_manual_tecnico()
    generar_manual_usuario()
