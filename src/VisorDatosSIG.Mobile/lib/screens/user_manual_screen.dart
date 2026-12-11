import 'package:flutter/material.dart';

class UserManualScreen extends StatelessWidget {
  const UserManualScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Manual de Usuario'),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Guía Operativa del Visor SIG',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
          ),
          const SizedBox(height: 4),
          const Text(
            'Instrucciones de uso para cada perfil de usuario en San Ignacio de Velasco.',
            style: TextStyle(fontSize: 12, color: Color(0xFF6B6E67)),
          ),
          const SizedBox(height: 16),

          _buildSeccionGuia(
            titulo: '1. Perfil Consultor Territorial',
            icono: Icons.visibility_outlined,
            color: const Color(0xFF475569),
            pasos: [
              'Ingrese con usuario "consultor" o mediante el botón de Acceso Rápido.',
              'En el panel de Inicio puede observar las métricas actualizadas de Manzanas, Lotes, Códigos Fijos y Red Vial.',
              'En "Consultas" puede buscar por Código Fijo (ej. 4936), Titular, UV, Manzana o Lote.',
              'Filtre fácilmente entre Lotes con Medidor y Terrenos Baldíos mediante los chips temáticos.',
              'Al pulsar sobre cualquier predio, puede abrir la Ficha Catastral y ver su ubicación exacta en el mapa.',
              'Modo Solo Lectura: El perfil Consultor no puede modificar estados de corte.',
            ],
          ),
          const SizedBox(height: 14),

          _buildSeccionGuia(
            titulo: '2. Perfil Operador de Campo',
            icono: Icons.build_outlined,
            color: const Color(0xFF1E40AF),
            pasos: [
              'Ingrese con usuario "operador" para tareas de inspección técnica.',
              'En "Consultas", use el filtro "Para Corte" para ver los suministros con corte programado en el municipio.',
              'Use el filtro "Cortados" para verificar reconexiones ejecutadas.',
              'Abra la Ficha Detallada de cualquier suministro y pulse "Actualizar Estado".',
              'Seleccione el nuevo estado (Normal, Para Corte, Cortado, Baja Parcial, Baja Total) e ingrese el motivo.',
              'El cambio se sincroniza en tiempo real con la base de datos SQL Server y queda registrado en la bitácora con su usuario.',
            ],
          ),
          const SizedBox(height: 14),

          _buildSeccionGuia(
            titulo: '3. Perfil Administrador',
            icono: Icons.admin_panel_settings_outlined,
            color: const Color(0xFFB45309),
            pasos: [
              'Ingrese con usuario "admin" para acceso total al sistema.',
              'En el menú lateral o en el Dashboard encontrará el módulo "Administración del Sistema".',
              'Acceda a la gestión de Usuarios, verificación de Roles y Permisos (RBAC), Catálogo técnico de Capas, Historial de Migraciones espaciales y Bitácora de eventos.',
              'Controle el universo completo de los 15.280 lotes y 6.271 medidores de San Ignacio de Velasco.',
            ],
          ),
          const SizedBox(height: 14),

          _buildSeccionGuia(
            titulo: '4. Visor Cartográfico y Estilos de Mapa',
            icono: Icons.layers_outlined,
            color: const Color(0xFF2563EB),
            pasos: [
              'Pulse el botón flotante de Capas para alternar entre cartografía Topográfica (OpenTopoMap), Satelital HD (Esri) y Calles Urbano (OpenStreetMap), idéntico a la versión Web.',
              'Al buscar un lote específico, el mapa lo aislará automáticamente con un Pin destacado para que los demás puntos no le confundan la vista.',
              'Puede pulsar "Ver todos" en cualquier momento para volver a ver los medidores circundantes.',
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSeccionGuia({
    required String titulo,
    required IconData icono,
    required Color color,
    required List<String> pasos,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Color(0xFFE5E2D8)),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
                  child: Icon(icono, color: color, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titulo,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color),
                  ),
                ),
              ],
            ),
            const Divider(height: 18),
            ...pasos.map((p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF2563EB))),
                      Expanded(
                        child: Text(p, style: const TextStyle(fontSize: 11, height: 1.3, color: Color(0xFF2C2D2A))),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
