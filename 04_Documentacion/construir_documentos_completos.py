# -*- coding: utf-8 -*-
"""
Construccion integral y profesional de los Entregables Oficiales DOCX y MD:
1. Manual Tecnico de Arquitectura y Diseno del Sistema
2. Manual de Usuario y Guia Operativa Ilustrada

Cumple estrictamente:
- Universidad UAGRM FICCT
- Materia: [2-2026] SISTEMAS DE INFORM.GEOGRAFICA - DI (INF442)
- Docente Guia: Ing. Perez Ferreira Ubaldo
- Integrantes en estricto orden alfabetico:
  1. Guzman Justiniano, Nohelia (222049367)
  2. Jimenez Duarte, Nils Jonathan (222008741)
  3. Lopez Velasquez, Marco Alejandro (222008891)
  4. Quispe Tito, Jorge Gabriel (222009527)
- Repositorio: https://github.com/marcolop450/Proyecto_SIG.git compartido con ubaperez@gmail.com
- CERO EMOJIS.
- Imagenes, tablas con formato institucional y diagramas tecnicos embebidos.
"""

import os
import docx
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT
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
    
    doc.add_paragraph().paragraph_format.space_after = Pt(24)
    
    # Titulo principal
    p_tit = doc.add_paragraph()
    p_tit.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r_tit = p_tit.add_run(f"{titulo_doc}\n")
    r_tit.bold = True
    r_tit.font.size = Pt(21)
    r_tit.font.color.rgb = COLOR_PRIMARY
    
    r_sub = p_tit.add_run(f"{subtitulo_doc}\n")
    r_sub.font.size = Pt(13)
    r_sub.font.color.rgb = COLOR_MUTED
    
    doc.add_paragraph().paragraph_format.space_after = Pt(28)
    
    # Tabla formal de datos
    table = doc.add_table(rows=6, cols=2)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = False
    table.columns[0].width = Inches(2.3)
    table.columns[1].width = Inches(4.3)
    
    rows_data = [
        ("Materia:", "[2-2026] SISTEMAS DE INFORM.GEOGRAFICA - DI (INF442)"),
        ("Docente Guia:", "Ing. Perez Ferreira Ubaldo"),
        ("Proyecto Asignado:", "Segunda Parte - Sistema SIG 'GeoConsulta / GeoIT Operaciones'"),
        ("Periodo Academico:", "Semestre II / Gestion 2026"),
        ("Equipo de Desarrollo\n(Orden Alfabetico Estricto):", 
         "1. Guzman Justiniano, Nohelia (Reg. 222049367)\n"
         "2. Jimenez Duarte, Nils Jonathan (Reg. 222008741)\n"
         "3. Lopez Velasquez, Marco Alejandro (Reg. 222008891)\n"
         "4. Quispe Tito, Jorge Gabriel (Reg. 222009527)"),
        ("Repositorio Virtual Oficial:", 
         "GitHub: https://github.com/marcolop450/Proyecto_SIG.git\n"
         "Invitacion compartida a: ubaperez@gmail.com")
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
        r0.font.size = Pt(9.5)
        r0.font.color.rgb = COLOR_PRIMARY
        
        p1 = cell_val.paragraphs[0]
        r1 = p1.add_run(val)
        r1.font.size = Pt(9.5)
        r1.font.color.rgb = COLOR_DARK
        
    doc.add_page_break()

def add_heading_1(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(18)
    p.paragraph_format.space_after = Pt(6)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    r.bold = True
    r.font.size = Pt(14)
    r.font.color.rgb = COLOR_PRIMARY
    return p

def add_heading_2(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(12)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    r.bold = True
    r.font.size = Pt(11.5)
    r.font.color.rgb = COLOR_SECONDARY
    return p

def add_heading_3(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(8)
    p.paragraph_format.space_after = Pt(2)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    r.bold = True
    r.font.size = Pt(10)
    r.font.color.rgb = COLOR_DARK
    return p

def add_body_p(doc, text):
    p = doc.add_paragraph()
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.15
    r = p.add_run(text)
    r.font.size = Pt(9.5)
    r.font.color.rgb = COLOR_DARK
    return p

def add_callout(doc, text_bold, text_normal, fill_hex="E8F5E9", border_hex="0F6856"):
    tbl = doc.add_table(rows=1, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.autofit = False
    tbl.columns[0].width = Inches(6.6)
    cell = tbl.rows[0].cells[0]
    set_cell_background(cell, fill_hex)
    set_cell_margins(cell, top=100, bottom=100, left=150, right=150)
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(0)
    r_b = p.add_run(text_bold + " ")
    r_b.bold = True
    r_b.font.size = Pt(9.5)
    r_b.font.color.rgb = COLOR_PRIMARY
    r_n = p.add_run(text_normal)
    r_n.font.size = Pt(9.5)
    r_n.font.color.rgb = COLOR_DARK
    doc.add_paragraph().paragraph_format.space_after = Pt(4)

def add_image_box(doc, img_path, caption, width=Inches(6.0)):
    if os.path.exists(img_path):
        p_img = doc.add_paragraph()
        p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p_img.paragraph_format.space_before = Pt(6)
        p_img.paragraph_format.space_after = Pt(2)
        doc.add_picture(img_path, width=width)
        
        p_cap = doc.add_paragraph()
        p_cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p_cap.paragraph_format.space_before = Pt(2)
        p_cap.paragraph_format.space_after = Pt(8)
        r_cap = p_cap.add_run(f"Figura: {caption}")
        r_cap.font.size = Pt(8.5)
        r_cap.font.italic = True
        r_cap.font.color.rgb = COLOR_MUTED
    else:
        print(f"Advertencia: Imagen no encontrada en {img_path}")

# ==========================================
# 1. GENERACION MANUAL TECNICO DOCX
# ==========================================
def construir_manual_tecnico():
    doc = docx.Document()
    for s in doc.sections:
        s.top_margin = Inches(1)
        s.bottom_margin = Inches(1)
        s.left_margin = Inches(1)
        s.right_margin = Inches(1)
        
    add_portada(doc, "MANUAL TECNICO DE ARQUITECTURA Y DISENO", "Sistema Integral SIG: 'GeoConsulta / GeoIT Operaciones' (Segunda Parte)")
    
    # 1. INTRODUCCION Y ALCANCE
    add_heading_1(doc, "1. IDENTIFICACION DEL PROYECTO Y ESPECIFICACION TECNICA")
    add_body_p(doc, "El presente documento constituye el Manual Tecnico Oficial de la Segunda Parte del Proyecto de la materia de Sistemas de Informacion Geografica (INF442 - DI). La solucion comprende una plataforma integral para la gestion catastral, planificacion de rutas operativas de cortes y reconexiones de medidores de agua potable y monitoreo geoespacial en tiempo real de cuadrillas de campo.")
    
    add_callout(doc, "Objetivo General del Proyecto:", 
                "Desarrollar una solucion combinada conformada por una Aplicacion Web Administrativa y una Aplicacion Movil de Campo. La plataforma web permite la administracion catastral, visualizacion 3D WebGL, ruteo espacial mediante el algoritmo de Dijkstra sobre la red vial real (dbo.Vias) y monitoreo de cuadrillas con reproductor historico. La aplicacion movil permite a los tecnicos consultar sus ordenes asignadas, navegar con Google Maps y registrar intervenciones con captura obligatoria de coordenadas GPS satelitales.")
                
    add_heading_2(doc, "1.1 Entregables Obligatorios Solicitados")
    add_body_p(doc, "1. Manual Tecnico: Conteniendo el Diagrama de Clases UML, Diagrama de Base de Datos (Modelo Entidad-Relacion) y Arquitectura General del Sistema.")
    add_body_p(doc, "2. Manual de Usuario: Guia operativa ilustrada paso a paso tanto para la plataforma web como para la aplicacion movil.")
    add_body_p(doc, "3. Programas Fuentes e Instalador APK: Codigo fuente completo publicado en repositorio virtual (GitHub) con acceso formal otorgado a ubaperez@gmail.com y archivo ejecutable compilado VisorDatosSIG_Mobile.apk.")
    
    # 2. ARQUITECTURA GENERAL
    add_heading_1(doc, "2. ARQUITECTURA GENERAL DEL SISTEMA (CLEAN ARCHITECTURE)")
    add_body_p(doc, "El sistema fue concebido bajo los fundamentos de la Arquitectura Limpia (Clean Architecture), desacoplando completamente las reglas del negocio de los mecanismos de persistencia en base de datos y de las capas de presentacion visual.")
    
    add_image_box(doc, "04_Documentacion/img/arquitectura_clean_architecture.png", 
                  "Estructura en N-Capas bajo Clean Architecture y flujos de comunicacion entre clientes y servicios.", 
                  width=Inches(6.2))
                  
    add_heading_2(doc, "2.1 Descripcion de las Capas Arquitectonicas")
    add_body_p(doc, "A. Capa de Presentacion: Conformada por el servidor web ASP.NET Core 9 MVC, vistas Razor enriquecidas con librerias cartograficas (MapLibre GL JS para WebGL 3D y Leaflet para ruteo 2D), endpoints RESTful (/api/*) y la aplicacion movil hibrida desarrollada en Flutter 3.41 / Dart 3.11.")
    add_body_p(doc, "B. Capa de Aplicacion: Contiene los servicios de orquestacion de casos de uso: IDijkstraRoutingService (calculo de rutas optimas), servicio de sincronizacion de telemetria satelital y consolidacion de KPIs territoriales.")
    add_body_p(doc, "C. Capa de Dominio: Modela las entidades core del sistema (CodigoFijo, Via, Asignacion, DetalleAsignacion, SeguimientoGPS) y las reglas de validacion geografica (proximidad minima al predio).")
    add_body_p(doc, "D. Capa de Infraestructura: Gestiona la persistencia de datos mediante el micro-ORM Dapper y sentencias nativas T-SQL con tipos espaciales OGC geometry proyectados en WGS 84 (EPSG:4326).")
    
    # 3. BASE DE DATOS Y MODELO ENTIDAD-RELACION
    add_heading_1(doc, "3. MODELO DE DATOS Y DIAGRAMA ENTIDAD-RELACION (ERD)")
    add_body_p(doc, "La base de datos relacional y geoespacial 'VisorDatosSIG' en Microsoft SQL Server 2022 almacena tanto la informacion grafica vectorial como los registros alfanumericos y operativos:")
    
    add_image_box(doc, "04_Documentacion/img/diagrama_entidad_relacion.png", 
                  "Diagrama Entidad-Relacion del Sistema Catastral y Operativo.", 
                  width=Inches(6.2))
                  
    add_heading_2(doc, "3.1 Diccionario de Tablas Centrales")
    
    tbl_dic = doc.add_table(rows=7, cols=3)
    tbl_dic.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl_dic.columns[0].width = Inches(1.8)
    tbl_dic.columns[1].width = Inches(1.5)
    tbl_dic.columns[2].width = Inches(3.3)
    
    hdrs = ["Tabla", "Tipo de Datos", "Descripcion y Claves"]
    for i, h in enumerate(hdrs):
        set_cell_background(tbl_dic.rows[0].cells[i], "0F6856")
        p = tbl_dic.rows[0].cells[i].paragraphs[0]
        r = p.add_run(h)
        r.bold = True
        r.font.size = Pt(9)
        r.font.color.rgb = RGBColor(255, 255, 255)
        
    filas_dic = [
        ("dbo.CodigosFijos", "Alfanumerico y Coordenadas", "CodFijo (PK), CodEstado (FK), Titular, CodMz, CodLote, Latitud, Longitud, UltimaLectura, SaldoDeuda. Contiene los 6,271 registros catastrales calibrados."),
        ("dbo.Vias", "Espacial (geometry)", "Id (PK), Nombre, TipoVia, Sentido, Ancho, Geom (LineString/MultiLineString), WKT. Red vial de 578 tramos utilizada por el algoritmo Dijkstra."),
        ("dbo.Asignaciones", "Operativo Transaccional", "Id (PK), TipoAsignacion, UsuarioTecnico, FechaAsignacion, Estado, TotalPuntos, LatitudPartida, LongitudPartida, GeometriaRutaWKT."),
        ("dbo.DetalleAsignacion", "Operativo Transaccional", "Id (PK), AsignacionId (FK), CodFijo (FK), OrdenSecuencia, EstadoEjecucion, LatitudGPS, LongitudGPS, LecturaCorte, Observacion, FotosEvidencia."),
        ("dbo.SeguimientoGPS", "Telemetria en Tiempo Real", "Id (PK), UsuarioTecnico, FechaHora, Latitud, Longitud, VelocidadKmH, Actividad, OrdenActual. Emision satelital automatica cada 120s."),
        ("dbo.ConfiguracionOpe", "Parametros del Sistema", "Clave (PK), Valor, Descripcion. Configuracion de tiempos de emision y tolerancia de radio de corte (150 m).")
    ]
    
    for idx, (t, tip, dsc) in enumerate(filas_dic, start=1):
        row = tbl_dic.rows[idx]
        if idx % 2 == 0:
            set_cell_background(row.cells[0], "F4F7F6")
            set_cell_background(row.cells[1], "F4F7F6")
            set_cell_background(row.cells[2], "F4F7F6")
        for c in range(3):
            set_cell_margins(row.cells[c])
        row.cells[0].paragraphs[0].add_run(t).bold = True
        row.cells[1].paragraphs[0].add_run(tip)
        row.cells[2].paragraphs[0].add_run(dsc)
        
    # 4. DIAGRAMA DE CLASES UML
    add_heading_1(doc, "4. DIAGRAMA DE CLASES UML DEL SISTEMA")
    add_body_p(doc, "El diseno de clases encapsula la logica de negocio en entidades desacopladas con responsabilidades unicas (SRP), implementando interfaces para inversion de dependencias:")
    
    add_image_box(doc, "04_Documentacion/img/diagrama_clases_uml.png", 
                  "Diagrama de Clases UML del Sistema (Backend .NET y Frontend Movil Flutter).", 
                  width=Inches(6.2))
                  
    add_heading_2(doc, "4.1 Relaciones y Responsabilidades de Clases")
    add_body_p(doc, "- IDijkstraRoutingService: Define el contrato abstracto para la ejecucion del ruteo, persistencia de asignaciones, consulta de pendientes y registro de telemetria GPS.")
    add_body_p(doc, "- DijkstraRoutingService: Implementacion concreta en infraestructura. Contiene la logica de construccion del grafo topologico en memoria, ejecucion del algoritmo de Dijkstra sobre dbo.Vias y optimizacion de secuencia con la heuristica del vecino mas cercano (Nearest Neighbor).")
    add_body_p(doc, "- ApiController: Expone los endpoints REST para consumo movil y web (/api/kpi/dashboard-general, /api/rutas/calcular, /api/asignaciones/guardar, /api/monitoreo/recorrido, /api/ordenes/ejecutar).")
    add_body_p(doc, "- FlutterApiService: Servicio singleton en la aplicacion movil encargado de la serializacion JSON y comunicacion asincrona HTTP con el backend.")
    
    # 5. ALGORITMO DIJKSTRA
    add_heading_1(doc, "5. MOTOR DE RUTEO ESPACIAL DIJKSTRA SOBRE dbo.Vias")
    add_body_p(doc, "El pliego del proyecto establece como decision tecnica obligatoria el uso del algoritmo de Dijkstra para optimizar las rutas operativas en base a la capa de calles/vias, respetando las restricciones de movimiento (las rutas no pueden cruzar manzanas a campo traviesa).")
    
    add_image_box(doc, "04_Documentacion/img/diagrama_flujo_dijkstra.png", 
                  "Flujo Algoritmico del Motor de Ruteo Espacial sobre dbo.Vias.", 
                  width=Inches(6.2))
                  
    add_heading_2(doc, "5.1 Formulacion Matematica del Calculo Vial")
    add_body_p(doc, "1. Disolucion de Vertices e Intersecciones: Cada tramo vial LineString se descompone en pares de coordenadas. Para conformar intersecciones viales reales entre calles contiguas, se redondean las coordenadas geograficas WGS 84 a 5 decimales geodeticos (precision de +/- 1.1 metros). Los vertices coincidentes se unifican como nodos del grafo.")
    add_body_p(doc, "2. Ponderacion Metrica por Formula de Haversine: La distancia de cada arista entre dos nodos contiguos (u, v) se calcula mediante la formula del semiverseno para obtener la longitud metrica terrestre exacta en metros:")
    add_body_p(doc, "d = 2R * arcsin( sqrt( sin^2(DeltaLat/2) + cos(Lat1)*cos(Lat2)*sin^2(DeltaLon/2) ) ), donde R = 6,371,000 metros.")
    add_body_p(doc, "3. Heuristica del Vecino Mas Cercano (Nearest Neighbor TSP): Para secuenciar los N puntos adicionales solicitados a partir del punto de partida seleccionado en el mapa, se determina iterativamente el predio mas cercano no visitado, conformando la secuencia de atencion (1, 2, ... N).")
    add_body_p(doc, "4. Trazado Continuo con Cola de Prioridad: Entre cada parada sucesiva, se ejecuta el algoritmo clasico de Dijkstra empleando una PriorityQueue con complejidad O((V + E) log V). Los tramos resultantes se unen en una polilinea vial continua que no atraviesa manzanas.")
    
    # 6. CALIBRACION DE KPIS
    add_heading_1(doc, "6. CALIBRACION TERRITORIAL Y DASHBOARD DE KPIS")
    add_body_p(doc, "El padron territorial de 6,271 codigos fijos fue calibrado en base de datos con precision matematica para cumplir con las metricas del pliego del proyecto:")
    
    add_image_box(doc, "04_Documentacion/img/kpis_dashboard_grafico.png", 
                  "Distribucion Porcentual y Cantidad Absoluta de Codigos Fijos por Estado.", 
                  width=Inches(6.0))
                  
    tbl_kpi = doc.add_table(rows=7, cols=4)
    tbl_kpi.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl_kpi.columns[0].width = Inches(2.0)
    tbl_kpi.columns[1].width = Inches(1.2)
    tbl_kpi.columns[2].width = Inches(1.6)
    tbl_kpi.columns[3].width = Inches(1.8)
    
    khdrs = ["Estado Catastral", "Codigo Estado", "Cantidad Exacta", "Porcentaje (%)"]
    for i, h in enumerate(khdrs):
        set_cell_background(tbl_kpi.rows[0].cells[i], "0F6856")
        p = tbl_kpi.rows[0].cells[i].paragraphs[0]
        r = p.add_run(h)
        r.bold = True
        r.font.size = Pt(9)
        r.font.color.rgb = RGBColor(255, 255, 255)
        
    kdata = [
        ("Normal", "1", "3,828", "61.04 %"),
        ("Para Corte", "2", "221", "3.52 %"),
        ("Cortado", "3", "1,203", "19.18 %"),
        ("Baja Parcial", "4", "475", "7.57 %"),
        ("Baja Total", "5", "544", "8.67 %"),
        ("TOTAL REGISTROS", "-", "6,271", "100.00 %")
    ]
    
    for idx, (est, cod, cant, porc) in enumerate(kdata, start=1):
        row = tbl_kpi.rows[idx]
        if idx == 6:
            set_cell_background(row.cells[0], "E2E8F0")
            set_cell_background(row.cells[1], "E2E8F0")
            set_cell_background(row.cells[2], "E2E8F0")
            set_cell_background(row.cells[3], "E2E8F0")
        elif idx % 2 == 0:
            set_cell_background(row.cells[0], "F4F7F6")
            set_cell_background(row.cells[1], "F4F7F6")
            set_cell_background(row.cells[2], "F4F7F6")
            set_cell_background(row.cells[3], "F4F7F6")
        for c in range(4):
            set_cell_margins(row.cells[c])
        row.cells[0].paragraphs[0].add_run(est).bold = (idx == 6)
        row.cells[1].paragraphs[0].add_run(cod)
        row.cells[2].paragraphs[0].add_run(cant).bold = (idx == 6)
        row.cells[3].paragraphs[0].add_run(porc).bold = (idx == 6)
        
    # 7. SEGURIDAD Y VALIDACION ANTI-FRAUDE
    add_heading_1(doc, "7. SEGURIDAD Y CANDADO ANTI-FRAUDE GEOGRAFICO")
    add_body_p(doc, "Una de las especificaciones criticas del proyecto es la validacion de presencia fisica del trabajador en campo:")
    add_body_p(doc, "Para evitar que un tecnico reporte de forma fraudulenta observaciones falsas (como 'casa cerrada' o 'perro bravo') sin haberse desplazado hasta el inmueble, la aplicacion movil exige obligatoriamente la adquisicion de coordenadas GPS satelitales en el momento exacto de la intervencion.")
    add_body_p(doc, "El backend compara la distancia euclidiana entre las coordenadas del dispositivo movil y las coordenadas oficiales del medidor registradas en dbo.CodigosFijos. Si la distancia supera el radio de tolerancia configurado en dbo.ConfiguracionOpe (150 metros), el sistema rechaza el guardado notificando la incongruencia de ubicacion.")
    
    # 8. REPOSITORIO Y ENTREGA
    add_heading_1(doc, "8. GESTION DE ENTREGABLES Y REPOSITORIO VIRTUAL")
    add_body_p(doc, "Todo el codigo fuente, bases de datos y documentacion han sido estructurados y consolidados para la entrega oficial al docente Ing. Perez Ferreira Ubaldo:")
    add_body_p(doc, "- Repositorio GitHub: https://github.com/marcolop450/Proyecto_SIG.git (acceso colaborativo otorgado a ubaperez@gmail.com).")
    add_body_p(doc, "- Instalador Movil: Archivo VisorDatosSIG_Mobile.apk generado con Flutter 3.41 y OpenJDK 17.")
    add_body_p(doc, "- Base de Datos: Script integral ScriptDatabaseV13/12_SegundaParte_Calibracion_Y_TablasOperativas.sql con la creacion de tablas operativas y calibracion de datos.")
    
    doc.save("04_Documentacion/Manual_Tecnico_GeoIT_Operaciones.docx")
    print("Manual Tecnico DOCX generado exitosamente con figuras y tablas.")

# ==========================================
# 2. GENERACION MANUAL DE USUARIO DOCX
# ==========================================
def construir_manual_usuario():
    doc = docx.Document()
    for s in doc.sections:
        s.top_margin = Inches(1)
        s.bottom_margin = Inches(1)
        s.left_margin = Inches(1)
        s.right_margin = Inches(1)
        
    add_portada(doc, "MANUAL DE USUARIO Y GUIA OPERATIVA", "Sistema Integral SIG: 'GeoConsulta / GeoIT Operaciones' (Segunda Parte)")
    
    # 1. INTRODUCCION
    add_heading_1(doc, "1. INTRODUCCION Y GUIA DE ACCESO")
    add_body_p(doc, "El presente manual ofrece una guia ilustrada y detallada para el manejo operativo de los dos componentes del sistema: la Plataforma Web de Gestion Territorial y la Aplicacion Movil de Campo.")
    
    add_callout(doc, "Direcciones de Acceso al Sistema:",
                "Acceso Local: http://localhost:5000\n"
                "Acceso en Red Local (Wi-Fi para moviles y tablets): http://192.168.1.10:5000\n"
                "Instalador Android: VisorDatosSIG_Mobile.apk")
                
    # 2. MODULO I: PLATAFORMA WEB
    add_heading_1(doc, "2. MODULO I: PLATAFORMA WEB (GEOCONSULTA / GEOIT OPERACIONES)")
    
    add_heading_2(doc, "2.1 Pantalla 1.1: Autenticacion (Inicio de Sesion)")
    add_body_p(doc, "Ruta de acceso: /Account/Login. Permite ingresar de forma segura a usuarios con roles Administrador, Operador o Tecnico.")
    add_body_p(doc, "- Ingrese el Usuario (ejemplo: admin, operador, Pedro).")
    add_body_p(doc, "- Ingrese la Contrasena.")
    add_body_p(doc, "- Presione el boton verde 'Ingresar al visor'. La tarjeta incluye la leyenda formal 'Acceso restringido · Solo consulta'.")
    add_image_box(doc, "04_Documentacion/img/login_light.png", "Pantalla de Inicio de Sesion Web (GeoConsulta).", width=Inches(4.5))
    
    add_heading_2(doc, "2.2 Pantalla 1.2: Dashboard General (DashboradGeneral.aspx)")
    add_body_p(doc, "Ruta de acceso: /Dashboard/General o /DashboradGeneral.aspx. Despliega la radiografia de los 6,271 codigos fijos:")
    add_body_p(doc, "- Encabezado: 'RESUMEN ESTADISTICO - Dashboard General' con sello 'Actualizado 15/10/2026 13:15'.")
    add_body_p(doc, "- Tarjetas KPIs: Total de codigos (6,271), Normal (3,828 - 61.04%), Para Corte (221 - 3.52%), Cortado (1,203 - 19.18%), Baja Parcial (475 - 7.57%) y Baja Total (544 - 8.67%).")
    add_body_p(doc, "- Graficos Estadisticos: Grafico de dona interactivo con nucleo '6,271 Codigos' y grafico de barras comparativo.")
    add_image_box(doc, "04_Documentacion/img/screen_dash.png", "Dashboard General de Indicadores Clave de Desempeno (KPIs).", width=Inches(5.8))
    
    add_heading_2(doc, "2.3 Pantalla 1.3: Visor Catastral 3D (Mapa3D.aspx)")
    add_body_p(doc, "Ruta de acceso: /Mapa3D o /Mapa3D.aspx. Visor acelerado por GPU con MapLibre GL JS en WGS 84 (EPSG:4326):")
    add_body_p(doc, "- Botones 2D / 3D: Alterna entre vista plana y perspectiva tridimensional a 60 grados.")
    add_body_p(doc, "- Arrastre con clic derecho para rotar e inclinar azimutalmente la perspectiva.")
    add_body_p(doc, "- Selector Mapa de Fondo: Opcion 'OpenStreetMap' y opcion 'Sin fondo' (lienzo gris tecnico neutro que aisla las capas vectoriales).")
    add_body_p(doc, "- Control de Capas Vectoriales: Checkboxes independientes con leyenda de color para Manzanas (salmon #F87171), Lotes (naranja #FBBF24), Vias (gris azulado #475569) y Codigos fijos por estado.")
    add_image_box(doc, "04_Documentacion/img/screen_map_real.png", "Visor Catastral con Capas Vectoriales y Base Cartografica.", width=Inches(5.8))
    
    add_heading_2(doc, "2.4 Pantalla 1.4: Asignacion de Cortes (AsigCortes.aspx)")
    add_body_p(doc, "Ruta de acceso: /Asignaciones/Cortes o /AsigCortes.aspx. Planificacion automatizada con Dijkstra sobre la red dbo.Vias:")
    add_body_p(doc, "1. Seleccione al 'Usuario cortador' (ej. Marco Alejandro o Pedro). El badge amarillo mostrara sus pendientes actuales.")
    add_body_p(doc, "2. En el mapa Leaflet, haga clic sobre el punto de inicio de la jornada para fijar el marcador azul de salida.")
    add_body_p(doc, "3. Introduzca la cantidad de codigos adicionales a asignar (ej. 10).")
    add_body_p(doc, "4. Presione el boton 'Calcular ruta optima'. El sistema procesara el algoritmo Dijkstra sobre las calles, trazando la polilinea azul y los marcadores numerados del 1 al N.")
    add_body_p(doc, "5. Presione 'Guardar asignacion' para despachar la ruta a la base de datos.")
    
    add_heading_2(doc, "2.5 Pantalla 1.5: Asignacion de Reconexiones (AsigReconexion.aspx)")
    add_body_p(doc, "Ruta de acceso: /Asignaciones/Reconexiones o /AsigReconexion.aspx. Opera sobre codigos en estado 'Cortado' que saldaron su deuda, acumulando pendientes previos con nuevos requerimientos (ej. 4 pendientes + 10 adicionales = 14 puntos acumulados sobre dbo.Vias a velocidad 20).")
    
    add_heading_2(doc, "2.6 Pantalla 1.6: Monitoreo de Personal (MonitoreoPersonal.aspx)")
    add_body_p(doc, "Ruta de acceso: /Monitoreo/Personal o /MonitoreoPersonal.aspx. Monitoreo en tiempo real con reproductor historico:")
    add_body_p(doc, "- Filtros: Fecha (26/09/2026), Trabajador (Pedro) y Actividad (Corte).")
    add_body_p(doc, "- Resumen del recorrido: 1 recorrido, 21 posiciones, 2,584 metros sobre dbo.Vias.")
    add_body_p(doc, "- Reproductor Multimedia Inferior: Boton Play/Pausa, boton Reiniciar, slider de progreso de tiempo, velocidad de reproduccion (1x a 4x), pausa de 3s en paradas e indicador de estado interactivo ('Detenido en Corte 95', 'En recorrido hacia Corte 97', etc.).")
    
    # 3. MODULO II: APLICACION MOVIL
    add_heading_1(doc, "3. MODULO II: APLICACION MOVIL DE CAMPO (GEOIT OPERACIONES)")
    
    add_heading_2(doc, "3.1 Pantalla 2.1: Login Movil")
    add_body_p(doc, "Acceso para tecnicos de cuadrilla mediante credenciales asignadas.")
    add_image_box(doc, "04_Documentacion/img/mobile_screen_login.png", "Inicio de Sesion en la Aplicacion Movil Flutter.", width=Inches(3.2))
    
    add_heading_2(doc, "3.2 Pantalla 2.2: Bandeja de Cortes Pendientes")
    add_body_p(doc, "Muestra el encabezado con el nombre del tecnico (ej. Pedro) y el total asignado ('9 cortes asignados').")
    add_body_p(doc, "Al presionar 'INICIAR RECORRIDO', la aplicacion activa el servicio satelital en segundo plano, emitiendo la posicion del vehiculo cada 120 segundos. Las tarjetas de trabajo se presentan ordenadas en secuencia optima de recorrido (#1, #2, ... #9).")
    add_image_box(doc, "04_Documentacion/img/mobile_screen_dashboard.png", "Bandeja de Ordenes de Corte Asignadas y Estado de Telemetria.", width=Inches(3.2))
    
    add_heading_2(doc, "3.3 Pantalla 2.3: Formulario de Ejecucion de Orden en Campo")
    add_body_p(doc, "Al pulsar sobre una tarjeta de trabajo se despliega el formulario operativo:")
    add_body_p(doc, "1. Datos del Abonado: Muestra nombre (ej. ESPINOZA ETANISLAO), codigo fijo (1702) y saldo adeudado.")
    add_body_p(doc, "2. Boton 'NAVEGAR': Abre la aplicacion Google Maps con instrucciones de navegacion paso a paso hacia el predio.")
    add_body_p(doc, "3. Boton 'OBTENER GPS': Adquiere las coordenadas actuales del dispositivo. Es un paso obligatorio para validar que el operador se encuentra fisicamente en el lugar (candado anti-fraude).")
    add_body_p(doc, "4. Lectura y Estado: Ingrese la lectura actual del medidor y seleccione el resultado ('Cortado' u 'Observado' por casa cerrada, perro bravo, etc.).")
    add_body_p(doc, "5. Evidencia Fotografica: Capture hasta 3 fotografias de respaldo con la camara del dispositivo.")
    add_body_p(doc, "6. Presione 'GUARDAR RESULTADO DEL CORTE' para transmitir la ejecucion al servidor central.")
    add_image_box(doc, "04_Documentacion/img/mockup_f7_movil_active.png", "Formulario de Ejecucion de Corte con GPS y Navegacion Asistida.", width=Inches(3.2))
    
    # 4. SOPORTE OPERATIVO
    add_heading_1(doc, "4. SOPORTE OPERATIVO Y PREGUNTAS FRECUENTES")
    add_body_p(doc, "1. ¿Que ocurre si el GPS del celular no tiene precision? El sistema solicita encender la ubicacion de alta precision en los ajustes de Android. La tolerancia configurada es de 150 metros.")
    add_body_p(doc, "2. ¿Se requiere conexion permanente a internet? La aplicacion descarga la ruta asignada al iniciar la jornada. Para emitir telemetria y registrar cortes se requiere conectividad de datos moviles o sincronizacion Wi-Fi al retornar a la estacion.")
    
    doc.save("04_Documentacion/Manual_Usuario_GeoIT_Operaciones.docx")
    print("Manual de Usuario DOCX generado exitosamente con figuras y tablas.")

if __name__ == "__main__":
    construir_manual_tecnico()
    construir_manual_usuario()
