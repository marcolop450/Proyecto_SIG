import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'admin_screen.dart';
import 'user_manual_screen.dart';

class DashboardScreen extends StatefulWidget {
  final Function(int tabIndex, {String? filtro, String? query}) onNavigate;

  const DashboardScreen({super.key, required this.onNavigate});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _searchController = TextEditingController();
  Map<String, dynamic>? _stats;
  bool _loadingStats = true;

  @override
  void initState() {
    super.initState();
    ApiService.dataVersion.addListener(_onExternalDataChanged);
    _cargarEstadisticas();
  }

  void _onExternalDataChanged() {
    if (mounted) _cargarEstadisticas();
  }

  @override
  void dispose() {
    ApiService.dataVersion.removeListener(_onExternalDataChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _cargarEstadisticas() async {
    setState(() => _loadingStats = true);
    final stats = await ApiService.obtenerEstadisticas();
    if (mounted) {
      setState(() {
        _stats = stats;
        _loadingStats = false;
      });
    }
  }

  void _ejecutarBusqueda() {
    final query = _searchController.text.trim();
    widget.onNavigate(2, query: query.isNotEmpty ? query : null);
  }

  @override
  Widget build(BuildContext context) {
    final session = ApiService.currentUserSession;
    final nombre = session?.nombre ?? 'Usuario';
    final rolNombre = session?.roleDisplayName ?? 'Consultor Territorial';
    final isAdmin = session?.isAdmin ?? false;
    final isOperador = session?.isOperador ?? false;

    final Color roleColor = isAdmin
        ? const Color(0xFFB45309) // Gold / Amber
        : (isOperador
            ? const Color(0xFF1F382B) // Deep Blue
            : const Color(0xFF4F524C)); // Slate Gray

    final int totalManzanas = _stats?['totalManzanas'] as int? ?? 863;
    final int totalLotes = _stats?['totalLotes'] as int? ?? 15280;
    final int totalCodigosFijos = _stats?['totalCodigosFijos'] as int? ?? 6271;
    final int totalVias = _stats?['totalVias'] as int? ?? 578;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EC),
      appBar: AppBar(
        title: const Text('Inicio · Visor SIG'),
        backgroundColor: const Color(0xFF2E4636),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            tooltip: 'Actualizar métricas',
            onPressed: _cargarEstadisticas,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _cargarEstadisticas,
        color: const Color(0xFF2E4636),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Tarjeta de Identidad y Rol del Usuario
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFDCD8CC)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: roleColor.withValues(alpha: 0.15),
                      child: Text(
                        nombre.isNotEmpty ? nombre.substring(0, 1).toUpperCase() : 'U',
                        style: TextStyle(
                          color: roleColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nombre,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2C2D2A),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: roleColor,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  rolNombre.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isAdmin
                                      ? 'Control Total'
                                      : (isOperador ? 'Gestión de Cortes' : 'Solo Lectura'),
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 2. Buscador Territorial Rápido
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFDCD8CC)),
                ),
                child: TextField(
                  controller: _searchController,
                  onSubmitted: (_) => _ejecutarBusqueda(),
                  decoration: InputDecoration(
                    hintText: 'Buscar predio, UV, Mza, Lote o Cód. Fijo...',
                    hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF8C9086)),
                    prefixIcon: const Icon(Icons.search, size: 20, color: Color(0xFF2E4636)),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.arrow_forward, size: 18, color: Color(0xFF2E4636)),
                      onPressed: _ejecutarBusqueda,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    border: InputBorder.none,
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
              ),

              const SizedBox(height: 16),

              // 3. Métricas Territoriales (KPIs)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Métricas Territoriales',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2C2D2A),
                    ),
                  ),
                  if (_loadingStats)
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 8),

              // Grid de KPIs 2x2
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 1.55,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  // KPI 1: Manzanas
                  _buildKpiCard(
                    titulo: 'Manzanas',
                    valor: '1.109 Total',
                    subtitulo: '$totalManzanas registradas en BD',
                    icono: Icons.grid_view_outlined,
                    color: const Color(0xFF2E4636),
                    onTap: () => widget.onNavigate(1), // Ir al visor
                  ),

                  // KPI 2: Lotes
                  _buildKpiCard(
                    titulo: 'Lotes Catastrales',
                    valor: totalLotes.toString(),
                    subtitulo: 'Predios urbanos San Ignacio',
                    icono: Icons.crop_square_outlined,
                    color: const Color(0xFF8A6510),
                    onTap: () => widget.onNavigate(2, filtro: 'TODOS'),
                  ),

                  // KPI 3: Códigos Fijos
                  _buildKpiCard(
                    titulo: 'Códigos Fijos',
                    valor: totalCodigosFijos.toString(),
                    subtitulo: 'Medidores de agua potable',
                    icono: Icons.water_drop_outlined,
                    color: const Color(0xFF1F382B),
                    onTap: () => widget.onNavigate(2, filtro: 'CON_SUMINISTRO'),
                  ),

                  // KPI 4: Red Vial
                  _buildKpiCard(
                    titulo: 'Red Vial Urbana',
                    valor: '1.834 Ejes',
                    subtitulo: '$totalVias ejes registrados en BD',
                    icono: Icons.alt_route_outlined,
                    color: const Color(0xFF5B6154),
                    onTap: () => widget.onNavigate(1),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // 4. Módulos y Operaciones según Rol
              if (isAdmin) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.admin_panel_settings, size: 18, color: Color(0xFFB45309)),
                        SizedBox(width: 8),
                        Text(
                          'Administración del Sistema',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2C2D2A),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFF59E0B)),
                      ),
                      child: const Text(
                        'EXCLUSIVO ADMIN',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Color(0xFFF59E0B), width: 1.2),
                  ),
                  color: Colors.white,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB45309).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.people_outline, color: Color(0xFFB45309), size: 20),
                        ),
                        title: const Text(
                          'Usuarios del Sistema',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Cuentas activas, roles y contraseñas de acceso',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 0)),
                        ),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB45309).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.security, color: Color(0xFFB45309), size: 20),
                        ),
                        title: const Text(
                          'Perfiles y Permisos (RBAC)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Matriz de seguridad, privilegios de edición y consulta',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 1)),
                        ),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB45309).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.layers_outlined, color: Color(0xFFB45309), size: 20),
                        ),
                        title: const Text(
                          'Catálogo de Capas GIS',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Metadatos: Manzanas (863), Lotes (15.280), Medidores (6.271), Vías (578)',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 2)),
                        ),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB45309).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.history, color: Color(0xFFB45309), size: 20),
                        ),
                        title: const Text(
                          'Historial de Migraciones',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Ejecución ETL V13 y scripts espaciales en PostgreSQL / PostGIS',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 3)),
                        ),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB45309).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.receipt_long_outlined, color: Color(0xFFB45309), size: 20),
                        ),
                        title: const Text(
                          'Bitácora del Sistema',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Registro cronológico de auditoría y operaciones de usuarios',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 4)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (isOperador) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.build_outlined, size: 18, color: Color(0xFF1F382B)),
                        SizedBox(width: 8),
                        Text(
                          'Operaciones de Campo (Cuadrilla)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2C2D2A),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8EFEA),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFC89D3C)),
                      ),
                      child: const Text(
                        'EDICIÓN TÉCNICA',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F382B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Color(0xFFC89D3C), width: 1.2),
                  ),
                  color: Colors.white,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD97706).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.warning_amber_outlined, color: Color(0xFFD97706), size: 20),
                        ),
                        title: const Text(
                          'Suministros Para Corte (Estado 2)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Padrón programado para suspensión de servicio',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => widget.onNavigate(2, filtro: 'PARA_CORTE'),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.block_outlined, color: Color(0xFFDC2626), size: 20),
                        ),
                        title: const Text(
                          'Suministros Cortados (Estado 3)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Puntos con corte técnico ejecutado en campo',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => widget.onNavigate(2, filtro: 'CORTADO'),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D8258).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.check_circle_outline, color: Color(0xFF0D8258), size: 20),
                        ),
                        title: const Text(
                          'Suministros Activos (Estado 1)',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Servicio de agua regularizado y al día',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => widget.onNavigate(2, filtro: 'ACTIVO'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              if (!isAdmin && !isOperador) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.visibility_outlined, size: 18, color: Color(0xFF4F524C)),
                        SizedBox(width: 8),
                        Text(
                          'Consultas y Padrón Territorial',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2C2D2A),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF9F5),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: const Color(0xFFDFDBD1)),
                      ),
                      child: const Text(
                        'SOLO LECTURA',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF4F524C),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: const BorderSide(color: Color(0xFFDCD8CC)),
                  ),
                  color: Colors.white,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF8A6510).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.crop_square_outlined, color: Color(0xFF8A6510), size: 20),
                        ),
                        title: const Text(
                          'Padrón Catastral Completo',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          'Consulta de 15.280 lotes y predios en San Ignacio',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => widget.onNavigate(2, filtro: 'TODOS'),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F382B).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.water_drop_outlined, color: Color(0xFF1F382B), size: 20),
                        ),
                        title: const Text(
                          'Lotes con Medidor de Agua',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          '6.271 conexiones de agua registradas en catastro',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => widget.onNavigate(2, filtro: 'CON_SUMINISTRO'),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF5B6154).withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.landscape_outlined, color: Color(0xFF5B6154), size: 20),
                        ),
                        title: const Text(
                          'Terrenos Baldíos / Sin Medidor',
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        subtitle: const Text(
                          '9.009 predios sin conexión de agua activa',
                          style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                        onTap: () => widget.onNavigate(2, filtro: 'SIN_SUMINISTRO'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 5. Herramientas Cartográficas y Catastro
              const Text(
                'Herramientas Cartográficas',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C2D2A),
                ),
              ),
              const SizedBox(height: 8),

              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: Color(0xFFDCD8CC)),
                ),
                color: Colors.white,
                child: Column(
                  children: [
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E4636).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.map_outlined, color: Color(0xFF2E4636), size: 20),
                      ),
                      title: const Text(
                        'Visor Cartográfico',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        'Capas WMS/GeoJSON, manzanas, lotes y medidores',
                        style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                      onTap: () => widget.onNavigate(1),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF8A6510).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.search, color: Color(0xFF8A6510), size: 20),
                      ),
                      title: const Text(
                        'Consultas Temáticas y Padrón',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        'Búsqueda por UV, Manzana, Lote, Titular o Cód. Fijo',
                        style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                      onTap: () => widget.onNavigate(2),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4F524C).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.menu_book_outlined, color: Color(0xFF4F524C), size: 20),
                      ),
                      title: const Text(
                        'Manual de Usuario y Guía',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      subtitle: const Text(
                        'Instrucciones operativas para cada rol del sistema',
                        style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8C9086)),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const UserManualScreen()),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 5. Estado del Servidor y Base de Datos
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFE5E2D8)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF2E4636)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Servidor Activo · SRID 4326 WGS84 · San Ignacio de Velasco',
                        style: TextStyle(fontSize: 11, color: Color(0xFF5B6154)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String titulo,
    required String valor,
    required String subtitulo,
    required IconData icono,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: const Color(0xFFDCD8CC)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF6B6E67),
                  ),
                ),
                Icon(icono, size: 16, color: color),
              ],
            ),
            Text(
              valor,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              subtitulo,
              style: const TextStyle(fontSize: 10, color: Color(0xFF8C9086)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
