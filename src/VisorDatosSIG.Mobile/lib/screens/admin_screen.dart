import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';

class AdminScreen extends StatefulWidget {
  final int initialTabIndex;

  const AdminScreen({super.key, this.initialTabIndex = 0});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _usuarios = [];
  List<dynamic> _roles = [];
  List<dynamic> _bitacora = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this, initialIndex: widget.initialTabIndex);
    _cargarDatos();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() => _loading = true);
    try {
      final headers = <String, String>{};
      if (ApiService.sessionCookie != null) {
        headers['Cookie'] = ApiService.sessionCookie!;
      }

      // 1. Usuarios
      final resUsers = await http
          .get(Uri.parse('${ApiService.baseUrl}/api/admin/usuarios'), headers: headers)
          .timeout(const Duration(seconds: 4));
      if (resUsers.statusCode == 200) {
        _usuarios = jsonDecode(resUsers.body) as List<dynamic>;
      }

      // 2. Roles
      final resRoles = await http
          .get(Uri.parse('${ApiService.baseUrl}/api/admin/roles'), headers: headers)
          .timeout(const Duration(seconds: 4));
      if (resRoles.statusCode == 200) {
        _roles = jsonDecode(resRoles.body) as List<dynamic>;
      }

      // 3. Bitácora
      final resBit = await http
          .get(Uri.parse('${ApiService.baseUrl}/api/admin/bitacora'), headers: headers)
          .timeout(const Duration(seconds: 4));
      if (resBit.statusCode == 200) {
        _bitacora = jsonDecode(resBit.body) as List<dynamic>;
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EC),
      appBar: AppBar(
        title: const Text('Administración del Sistema'),
        backgroundColor: const Color(0xFF2E4636),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: const Color(0xFFD6DEC9),
          indicatorColor: const Color(0xFFC89D3C),
          indicatorWeight: 3,
          tabs: const [
            Tab(icon: Icon(Icons.people_outline, size: 18), text: 'Usuarios'),
            Tab(icon: Icon(Icons.shield_outlined, size: 18), text: 'Perfiles y Permisos'),
            Tab(icon: Icon(Icons.layers_outlined, size: 18), text: 'Catálogo de Capas'),
            Tab(icon: Icon(Icons.history, size: 18), text: 'Historial Migraciones'),
            Tab(icon: Icon(Icons.menu_book_outlined, size: 18), text: 'Bitácora'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Recargar datos',
            onPressed: _cargarDatos,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2E4636)),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTabUsuarios(),
                _buildTabPerfiles(),
                _buildTabCatalogoCapas(),
                _buildTabMigraciones(),
                _buildTabBitacora(),
              ],
            ),
    );
  }

  // 1. PESTAÑA: USUARIOS
  Widget _buildTabUsuarios() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Cuentas de Usuario Registradas',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
            ),
            Text(
              '${_usuarios.length} usuarios',
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B6E67)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_usuarios.isEmpty)
          _buildCardVacia('No se pudieron recuperar usuarios de la base de datos.')
        else
          ..._usuarios.map((u) {
            final login = u['login']?.toString() ?? '';
            final nombre = u['nombre']?.toString() ?? '';
            final roles = u['rolesAsignados']?.toString() ?? 'Sin Rol';
            final activo = u['activo'] == true || u['activo'] == 1;

            final isAdmin = roles.toLowerCase().contains('admin');
            final isOperador = roles.toLowerCase().contains('operador');
            final Color roleColor = isAdmin
                ? const Color(0xFFB45309)
                : (isOperador ? const Color(0xFF1E40AF) : const Color(0xFF475569));

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
                side: const BorderSide(color: Color(0xFFE5E2D8)),
              ),
              color: Colors.white,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: roleColor.withValues(alpha: 0.15),
                  child: Text(
                    nombre.isNotEmpty ? nombre.substring(0, 1).toUpperCase() : 'U',
                    style: TextStyle(fontWeight: FontWeight.bold, color: roleColor),
                  ),
                ),
                title: Row(
                  children: [
                    Text(nombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                      decoration: BoxDecoration(
                        color: activo ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        activo ? 'Activo' : 'Inactivo',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: activo ? const Color(0xFF065F46) : const Color(0xFF991B1B),
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 2),
                    Text('Usuario: @$login', style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67))),
                    const SizedBox(height: 2),
                    Text('Rol: $roles', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: roleColor)),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }

  // 2. PESTAÑA: PERFILES Y PERMISOS
  Widget _buildTabPerfiles() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Matriz de Roles y Permisos (RBAC)',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Control de acceso basado en roles para la gestión catastral y operativa en San Ignacio de Velasco.',
          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
        ),
        const SizedBox(height: 14),

        _buildPerfilCard(
          nombreRol: 'Administrador',
          descripcion: 'Control y configuración global del sistema SIG.',
          color: const Color(0xFFB45309),
          permisos: [
            'Acceso total a todas las capas y módulos territoriales',
            'Gestión completa de usuarios, contraseñas y permisos',
            'Modificación de estado de suministros y puntos de corte',
            'Acceso a bitácora del sistema y logs de migración',
            'Administración y sincronización de base de datos SQL Server',
          ],
        ),
        const SizedBox(height: 12),

        _buildPerfilCard(
          nombreRol: 'Operador de Campo',
          descripcion: 'Ejecución y registro de operaciones técnicas sobre el padrón.',
          color: const Color(0xFF1E40AF),
          permisos: [
            'Visor cartográfico interactivo con georreferenciación',
            'Consultas temáticas por UV, Manzana, Lote y Código Fijo',
            'Cambio de estado de suministro en campo (Normal, Para Corte, Cortado)',
            'Registro de auditoría vinculado a su cuenta de operador',
            'Restringido: No tiene acceso a módulos de administración ni usuarios',
          ],
        ),
        const SizedBox(height: 12),

        _buildPerfilCard(
          nombreRol: 'Consultor Territorial',
          descripcion: 'Exploración cartográfica y verificación de padrón de servicios.',
          color: const Color(0xFF475569),
          permisos: [
            'Visualización de capas cartográficas (Manzanas, Lotes, Vías, Medidores)',
            'Búsqueda territorial avanzada y exportación de fichas informativas',
            'Acceso de solo lectura a todos los registros catastrales',
            'Restringido: Bloqueada cualquier modificación de estados de corte',
            'Restringido: Sin acceso a la administración del sistema',
          ],
        ),
      ],
    );
  }

  // 3. PESTAÑA: CATÁLOGO DE CAPAS
  Widget _buildTabCatalogoCapas() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Catálogo de Capas Geográficas del Sistema',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Información espacial de San Ignacio de Velasco almacenada en Microsoft SQL Server Spatial.',
          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
        ),
        const SizedBox(height: 14),

        _buildCapaItem(
          nombre: 'Manzanas Urbanas',
          registros: '863 polígonos en BD (1.109 Total Catastral)',
          tipoGeom: 'MultiPolygon (geometry)',
          srid: 'EPSG:4326 (WGS 84)',
          icono: Icons.grid_view,
          color: const Color(0xFF2E4636),
        ),
        const SizedBox(height: 10),

        _buildCapaItem(
          nombre: 'Lotes Catastrales',
          registros: '15.280 predios urbanos delimitados',
          tipoGeom: 'MultiPolygon (geometry)',
          srid: 'EPSG:4326 (WGS 84)',
          icono: Icons.crop_square,
          color: const Color(0xFF8A6510),
        ),
        const SizedBox(height: 10),

        _buildCapaItem(
          nombre: 'Códigos Fijos / Medidores',
          registros: '6.271 conexiones hidrosanitarias registradas',
          tipoGeom: 'Point (geometry)',
          srid: 'EPSG:4326 (WGS 84)',
          icono: Icons.water_drop,
          color: const Color(0xFF1E40AF),
        ),
        const SizedBox(height: 10),

        _buildCapaItem(
          nombre: 'Red Vial Urbana',
          registros: '578 ejes viales en BD (1.834 Total Catastral)',
          tipoGeom: 'MultiLineString (geometry)',
          srid: 'EPSG:4326 (WGS 84)',
          icono: Icons.alt_route,
          color: const Color(0xFF5B6154),
        ),
      ],
    );
  }

  // 4. PESTAÑA: HISTORIAL MIGRACIONES
  Widget _buildTabMigraciones() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Historial de Migraciones Espaciales',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
        ),
        const SizedBox(height: 6),
        const Text(
          'Registro de ejecución de procesos ETL para la ingesta y estructuración de la cartografía municipal.',
          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
        ),
        const SizedBox(height: 14),

        _buildMigracionCard(
          script: 'ScriptDatabaseV13 / Migración Definitiva',
          fecha: 'Octubre 2026',
          estado: 'Concluida con Éxito (100%)',
          descripcion: 'Carga masiva de shapefiles a SQL Server, normalización de campos UV, Manzana y Lote, y generación de relaciones espaciales Point-in-Polygon.',
        ),
        const SizedBox(height: 10),

        _buildMigracionCard(
          script: '10_PuntosDeCorte_Y_FiltrosAvanzados.sql',
          fecha: 'Octubre 2026',
          estado: 'Ejecutado',
          descripcion: 'Indexación espacial y optimización de filtros temáticos por estado de suministro (Normal, Para Corte, Cortado).',
        ),
        const SizedBox(height: 10),

        _buildMigracionCard(
          script: '11_Fix_Busqueda_Y_Orden_Ascendente.sql',
          fecha: 'Octubre 2026',
          estado: 'Ejecutado',
          descripcion: 'Búsqueda unificada en UV, Manzana y Código Fijo en procedimiento almacenado dbo.sp_BuscarPrediosTotal.',
        ),
      ],
    );
  }

  // 5. PESTAÑA: BITÁCORA DEL SISTEMA
  Widget _buildTabBitacora() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Bitácora de Eventos y Operaciones',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
            ),
            Text(
              '${_bitacora.length} registros',
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B6E67)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_bitacora.isEmpty)
          _buildCardVacia('No hay eventos registrados en la bitácora del sistema.')
        else
          ..._bitacora.reversed.take(40).map((b) {
            final time = b['timestamp']?.toString() ?? '--:--:--';
            final tipo = b['tipo']?.toString() ?? 'INFO';
            final msg = b['mensaje']?.toString() ?? '';

            Color badgeColor = const Color(0xFF475569);
            if (tipo == 'EXITO') badgeColor = const Color(0xFF065F46);
            if (tipo == 'ADVERTENCIA') badgeColor = const Color(0xFF92400E);

            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFE5E2D8)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      time,
                      style: TextStyle(fontSize: 10, fontFamily: 'monospace', fontWeight: FontWeight.bold, color: badgeColor),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      msg,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF2C2D2A)),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildCardVacia(String mensaje) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFFE5E2D8)),
      ),
      child: Center(
        child: Text(
          mensaje,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: Color(0xFF6B6E67)),
        ),
      ),
    );
  }

  Widget _buildPerfilCard({
    required String nombreRol,
    required String descripcion,
    required Color color,
    required List<String> permisos,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Color(0xFFE5E2D8)),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
                  child: Text(
                    nombreRol.toUpperCase(),
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(descripcion, style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67))),
            const Divider(height: 16),
            ...permisos.map((p) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.check, size: 14, color: color),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(p, style: const TextStyle(fontSize: 11, color: Color(0xFF2C2D2A))),
                      ),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildCapaItem({
    required String nombre,
    required String registros,
    required String tipoGeom,
    required String srid,
    required IconData icono,
    required Color color,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: Color(0xFFE5E2D8)),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
              child: Icon(icono, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nombre, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF2C2D2A))),
                  const SizedBox(height: 2),
                  Text(registros, style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67))),
                  const SizedBox(height: 2),
                  Text('Tipo: $tipoGeom · $srid', style: const TextStyle(fontSize: 10, color: Color(0xFF8C9086))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMigracionCard({
    required String script,
    required String fecha,
    required String estado,
    required String descripcion,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: Color(0xFFE5E2D8)),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(script, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF2C2D2A))),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(estado, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFF065F46))),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(fecha, style: const TextStyle(fontSize: 10, color: Color(0xFF8C9086))),
            const SizedBox(height: 6),
            Text(descripcion, style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67))),
          ],
        ),
      ),
    );
  }
}
