# -*- coding: utf-8 -*-
"""
Generador de diagramas tecnicos de alta resolucion para la documentacion oficial.
CERO EMOJIS.
Paleta: #0F6856, #136F63, #1E293B, #F4F7F6
"""

import matplotlib.pyplot as plt
import matplotlib.patches as patches
import numpy as np

plt.rcParams['font.sans-serif'] = 'DejaVu Sans'
plt.rcParams['font.family'] = 'sans-serif'

def generar_grafico_kpis():
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(12, 5), facecolor='#FFFFFF')
    
    # 1. Grafico de Dona
    labels = ['Normal (61.04%)', 'Cortado (19.18%)', 'Baja Total (8.67%)', 'Baja Parcial (7.57%)', 'Para Corte (3.52%)']
    values = [3828, 1203, 544, 475, 221]
    colors = ['#4CAF50', '#E53935', '#1E242B', '#6D4C41', '#FF8A00']
    
    wedges, texts, autotexts = ax1.pie(values, labels=labels, autopct='%1.1f%%',
                                      startangle=140, colors=colors,
                                      wedgeprops=dict(width=0.4, edgecolor='white', linewidth=2),
                                      pctdistance=0.75,
                                      textprops=dict(color='#1E293B', fontsize=9))
    for at in autotexts:
        at.set_color('white')
        at.set_weight('bold')
        at.set_fontsize(8)
        
    ax1.text(0, 0, '6,271\nCodigos Fijos', ha='center', va='center', fontsize=12, fontweight='bold', color='#0F6856')
    ax1.set_title('Distribucion Porcentual de Codigos Fijos', fontsize=12, fontweight='bold', color='#0F6856', pad=15)
    
    # 2. Grafico de Barras Horizontales
    categorias = ['Normal', 'Cortado', 'Baja Total', 'Baja Parcial', 'Para Corte']
    cantidades = [3828, 1203, 544, 475, 221]
    y_pos = np.arange(len(categorias))
    
    bars = ax2.barh(y_pos, cantidades, color=colors, height=0.55, edgecolor='#E2E8F0')
    ax2.set_yticks(y_pos)
    ax2.set_yticklabels(categorias, fontsize=10, fontweight='bold', color='#1E293B')
    ax2.invert_yaxis()
    ax2.set_xlabel('Cantidad de Medidores / Conexiones', fontsize=10, color='#64748B')
    ax2.set_title('Cantidad de Medidores por Estado', fontsize=12, fontweight='bold', color='#0F6856', pad=15)
    ax2.spines['top'].set_visible(False)
    ax2.spines['right'].set_visible(False)
    ax2.spines['left'].set_color('#CBD5E1')
    ax2.spines['bottom'].set_color('#CBD5E1')
    ax2.set_facecolor('#F8FAFC')
    
    for bar in bars:
        width = bar.get_width()
        ax2.text(width + 40, bar.get_y() + bar.get_height()/2, f'{int(width):,}',
                 va='center', ha='left', fontsize=9, fontweight='bold', color='#1E293B')
                 
    plt.tight_layout()
    plt.savefig('04_Documentacion/img/kpis_dashboard_grafico.png', dpi=200, bbox_inches='tight')
    plt.close()
    print("Grafico de KPIs generado.")

def generar_diagrama_arquitectura():
    fig, ax = plt.subplots(figsize=(11, 7), facecolor='#FFFFFF')
    ax.axis('off')
    
    capas = [
        ("CAPA DE PRESENTACION (UI & CLIENTES)", [
            "Aplicacion Web ASP.NET Core 9 (Razor Views, Bootstrap 5, Leaflet, MapLibre GL 3D)",
            "Aplicacion Movil Flutter Android 3.41 (Dart 3.11, OpenStreetMap, GPS Tracker)",
            "Controlador REST API (/api/*) con DTOs de intercambio JSON"
        ], '#E8F5E9', '#1B5E20', 0.72),
        
        ("CAPA DE APLICACION (SERVICIOS Y CASOS DE USO)", [
            "IDijkstraRoutingService: Motor de Ruteo Espacial sobre dbo.Vias con PriorityQueue",
            "Servicio de Monitoreo y Telemetria Satelital en Tiempo Real (Ciclos de 120s)",
            "Motor de KPIs Estadisticos Territoriales y Mapeo DTOs / ViewModel"
        ], '#E0F2F1', '#004D40', 0.50),
        
        ("CAPA DE DOMINIO (ENTIDADES Y REGLAS DE NEGOCIO)", [
            "Entidades Maestras: CodigoFijo, Via, Asignacion, DetalleAsignacion, SeguimientoGPS",
            "Reglas de Validacion Anti-Fraude: Presencia GPS obligatoria (< 150m)",
            "Modelos de Enumeracion: Estados de Servicio (Normal, Para Corte, Cortado, Baja)"
        ], '#FFF8E1', '#F57F17', 0.28),
        
        ("CAPA DE INFRAESTRUCTURA Y PERSISTENCIA ESPACIAL", [
            "Dapper ORM de alto rendimiento para consultas SQL espaciales",
            "Microsoft SQL Server 2022 Spatial (Tipos geometry EPSG:4326, STGeomFromText)",
            "Tablas: dbo.Vias (578 tramos), dbo.CodigosFijos (6,271 medidores), dbo.Asignaciones"
        ], '#ECEFF1', '#263238', 0.06)
    ]
    
    ax.text(0.5, 0.96, 'ARQUITECTURA DEL SISTEMA: CLEAN ARCHITECTURE N-CAPAS', 
            ha='center', va='center', fontsize=14, fontweight='bold', color='#0F6856')
            
    for titulo, items, bg_col, border_col, y_bottom in capas:
        rect = patches.FancyBboxPatch((0.05, y_bottom), 0.90, 0.18,
                                      boxstyle="round,pad=0.015,rounding_size=0.015",
                                      facecolor=bg_col, edgecolor=border_col, linewidth=2)
        ax.add_patch(rect)
        ax.text(0.08, y_bottom + 0.145, titulo, fontsize=11, fontweight='bold', color=border_col)
        
        for i, item in enumerate(items):
            ax.text(0.10, y_bottom + 0.10 - (i * 0.04), f"• {item}", fontsize=9, color='#1E293B')
            
    for y_arr in [0.70, 0.48, 0.26]:
        ax.annotate('', xy=(0.5, y_arr - 0.02), xytext=(0.5, y_arr + 0.02),
                    arrowprops=dict(arrowstyle="->", color='#0F6856', lw=2))
                    
    plt.tight_layout()
    plt.savefig('04_Documentacion/img/arquitectura_clean_architecture.png', dpi=200, bbox_inches='tight')
    plt.close()
    print("Diagrama de arquitectura generado.")

def generar_diagrama_flujo_dijkstra():
    fig, ax = plt.subplots(figsize=(11, 6), facecolor='#FFFFFF')
    ax.axis('off')
    
    ax.text(0.5, 0.93, 'ALGORITMO DE RUTEO ESPACIAL DIJKSTRA SOBRE dbo.Vias', 
            ha='center', va='center', fontsize=13, fontweight='bold', color='#0F6856')
            
    pasos = [
        ("1. Carga de Red Vial", "Extraccion de 578 tramos WKT de dbo.Vias en EPSG:4326"),
        ("2. Topologia de Grafo", "Disolucion de nodos con precision de 5 decimales (+/-1.1m)"),
        ("3. Costo Haversine", "Ponderacion de aristas con formula del semiverseno (distancia metrica)"),
        ("4. Secuenciacion TSP", "Ordenamiento con heuristica del vecino mas cercano desde punto origen"),
        ("5. Dijkstra PriorityQueue", "Calculo del camino minimo entre paradas sobre calles reales"),
        ("6. Polilinea Vial", "Generacion de ruta continua respetando red vial (sin cruzar manzanas)")
    ]
    
    for i, (titulo, desc) in enumerate(pasos):
        x = 0.06 + (i % 3) * 0.31
        y = 0.55 if i < 3 else 0.18
        
        rect = patches.FancyBboxPatch((x, y), 0.27, 0.25,
                                      boxstyle="round,pad=0.015,rounding_size=0.015",
                                      facecolor='#F4F7F6', edgecolor='#0F6856', linewidth=1.5)
        ax.add_patch(rect)
        ax.text(x + 0.135, y + 0.18, titulo, ha='center', va='center', fontsize=10, fontweight='bold', color='#0F6856')
        ax.text(x + 0.135, y + 0.08, desc, ha='center', va='center', fontsize=8, color='#334155', wrap=True)
        
        if i < 2 or (i >= 3 and i < 5):
            ax.annotate('', xy=(x + 0.30, y + 0.125), xytext=(x + 0.27, y + 0.125),
                        arrowprops=dict(arrowstyle="->", color='#0F6856', lw=2))
        elif i == 2:
            ax.annotate('', xy=(0.85, 0.45), xytext=(0.85, 0.53),
                        arrowprops=dict(arrowstyle="->", color='#0F6856', lw=2))
                        
    plt.tight_layout()
    plt.savefig('04_Documentacion/img/diagrama_flujo_dijkstra.png', dpi=200, bbox_inches='tight')
    plt.close()
    print("Diagrama de flujo Dijkstra generado.")

if __name__ == "__main__":
    generar_grafico_kpis()
    generar_diagrama_arquitectura()
    generar_diagrama_flujo_dijkstra()
