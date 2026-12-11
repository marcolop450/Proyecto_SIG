import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'dashboard_screen.dart';
import 'map_screen.dart';
import 'search_screen.dart';
import 'profile_screen.dart';
import 'about_screen.dart';
import 'login_screen.dart';
import 'admin_screen.dart';
import 'user_manual_screen.dart';
import 'cortes_pendientes_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _TabItem {
  final String id;
  final Widget screen;
  final NavigationDestination destination;
  final IconData drawerIcon;
  final String drawerTitle;

  const _TabItem({
    required this.id,
    required this.screen,
    required this.destination,
    required this.drawerIcon,
    required this.drawerTitle,
  });
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedTabId = '';
  String _filtroConsultas = 'TODOS';
  String? _queryConsultas;

  void _handleNavigate(int tabIndex, {String? filtro, String? query}) {
    setState(() {
      if (tabIndex == 1) {
        _selectedTabId = 'visor';
      } else if (tabIndex == 2) {
        _selectedTabId = 'consultas';
      } else if (tabIndex == 3) {
        _selectedTabId = 'dashboard';
      } else if (tabIndex == 0) {
        _selectedTabId = 'ordenes';
      }
      if (filtro != null) _filtroConsultas = filtro;
      if (query != null) _queryConsultas = query;
    });
  }

  void _cerrarSesion() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar Sesión', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('¿Está seguro de que desea salir de HidroRed Móvil?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar', style: TextStyle(color: Color(0xFF6B6E67))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ApiService.logout();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB84A39),
              foregroundColor: Colors.white,
            ),
            child: const Text('Cerrar Sesión'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ApiService.currentUserSession;
    final nombre = session?.nombre ?? 'Usuario';
    final rolNombre = session?.roleDisplayName ?? 'Consultor Territorial';
    final isAdmin = session?.isAdmin ?? false;
    final isOperador = session?.isOperador ?? false;
    final isCortador = session?.isCortador ?? false;
    final isReconectador = session?.isReconectador ?? false;
    final isLecturador = session?.isLecturador ?? false;
    final canPlanificar = isAdmin || isOperador;
    final canEjecutar = canPlanificar || isCortador || isReconectador || isLecturador;

    final String? lockedActividad = canPlanificar
        ? null
        : (isCortador && !isReconectador ? 'Corte' : (isReconectador || isLecturador ? 'Reconexion' : null));

    final String ordenLabel = lockedActividad == 'Corte'
        ? 'Cortes'
        : (lockedActividad == 'Reconexion' ? 'Reconexiones' : 'Órdenes');

    final Color roleColor = isAdmin
        ? const Color(0xFF2563EB)
        : (isOperador
            ? const Color(0xFF0284C7)
            : (lockedActividad == 'Corte'
                ? const Color(0xFFDC2626)
                : (lockedActividad == 'Reconexion'
                    ? const Color(0xFF7C3AED)
                    : const Color(0xFF64748B))));

    final tabs = <_TabItem>[
      if (canEjecutar)
        _TabItem(
          id: 'ordenes',
          screen: CortesPendientesScreen(lockedTipoActividad: lockedActividad),
          destination: NavigationDestination(
            icon: const Icon(Icons.assignment_outlined),
            selectedIcon: const Icon(Icons.assignment, color: Color(0xFF2563EB)),
            label: ordenLabel,
          ),
          drawerIcon: Icons.assignment_outlined,
          drawerTitle: lockedActividad == 'Reconexion'
              ? 'Bandeja de Reconexiones Pendientes'
              : 'Bandeja de Cortes / Órdenes',
        ),
      if (canPlanificar || !canEjecutar)
        _TabItem(
          id: 'dashboard',
          screen: DashboardScreen(onNavigate: _handleNavigate),
          destination: const NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart, color: Color(0xFF2563EB)),
            label: 'Dashboard',
          ),
          drawerIcon: Icons.bar_chart_outlined,
          drawerTitle: 'Dashboard Estadístico',
        ),
      const _TabItem(
        id: 'visor',
        screen: MapScreen(),
        destination: NavigationDestination(
          icon: Icon(Icons.map_outlined),
          selectedIcon: Icon(Icons.map, color: Color(0xFF2563EB)),
          label: 'Visor',
        ),
        drawerIcon: Icons.map_outlined,
        drawerTitle: 'Visor Cartográfico',
      ),
      _TabItem(
        id: 'consultas',
        screen: SearchScreen(
          key: ValueKey('$_filtroConsultas-$_queryConsultas'),
          initialTipoPredio: _filtroConsultas,
          initialQuery: _queryConsultas,
        ),
        destination: const NavigationDestination(
          icon: Icon(Icons.search_outlined),
          selectedIcon: Icon(Icons.search, color: Color(0xFF2563EB)),
          label: 'Consultas',
        ),
        drawerIcon: Icons.search,
        drawerTitle: 'Consultas y Padrón',
      ),
      const _TabItem(
        id: 'perfil',
        screen: ProfileScreen(),
        destination: NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person, color: Color(0xFF2563EB)),
          label: 'Perfil',
        ),
        drawerIcon: Icons.person_outline,
        drawerTitle: 'Perfil y Permisos del Usuario',
      ),
    ];

    final defaultTabId = (!canPlanificar && canEjecutar) ? 'ordenes' : tabs.first.id;
    final activeId = tabs.any((t) => t.id == _selectedTabId) ? _selectedTabId : defaultTabId;
    final activeIndex = tabs.indexWhere((t) => t.id == activeId);

    return Scaffold(
      body: IndexedStack(
        index: activeIndex,
        children: tabs.map((t) => t.screen).toList(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: activeIndex,
        onDestinationSelected: (idx) {
          setState(() {
            _selectedTabId = tabs[idx].id;
            if (tabs[idx].id != 'consultas') {
              _filtroConsultas = 'TODOS';
              _queryConsultas = null;
            }
          });
        },
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFDBEAFE),
        destinations: tabs.map((t) => t.destination).toList(),
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFFF8FAFC),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(
                color: Color(0xFFEFF6FF),
                border: Border(bottom: BorderSide(color: Color(0xFFBFDBFE))),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFF2563EB),
                        child: Text(
                          nombre.isNotEmpty ? nombre.substring(0, 1).toUpperCase() : 'U',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nombre,
                              style: const TextStyle(color: Color(0xFF0F172A), fontSize: 14, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: roleColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                rolNombre.toUpperCase(),
                                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'HidroRed Móvil',
                    style: TextStyle(color: Color(0xFF0F172A), fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'Operaciones de Campo · EPSG:4326',
                    style: TextStyle(color: Color(0xFF475569), fontSize: 10),
                  ),
                ],
              ),
            ),
            for (final tab in tabs)
              ListTile(
                leading: Icon(
                  tab.drawerIcon,
                  color: tab.id == activeId ? const Color(0xFF2563EB) : const Color(0xFF334155),
                ),
                title: Text(
                  tab.drawerTitle,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: tab.id == activeId ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                selected: tab.id == activeId,
                onTap: () {
                  Navigator.pop(context);
                  setState(() => _selectedTabId = tab.id);
                },
              ),
            const Divider(),
            if (isAdmin) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'ADMINISTRACIÓN DEL SISTEMA',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB45309),
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.people_outline, color: Color(0xFFB45309)),
                title: const Text('Usuarios del Sistema', style: TextStyle(fontSize: 13)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 0)),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.security, color: Color(0xFFB45309)),
                title: const Text('Perfiles y Permisos (RBAC)', style: TextStyle(fontSize: 13)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 1)),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.layers_outlined, color: Color(0xFFB45309)),
                title: const Text('Catálogo de Capas GIS', style: TextStyle(fontSize: 13)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 2)),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.history, color: Color(0xFFB45309)),
                title: const Text('Historial Migraciones', style: TextStyle(fontSize: 13)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 3)),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined, color: Color(0xFFB45309)),
                title: const Text('Bitácora del Sistema', style: TextStyle(fontSize: 13)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminScreen(initialTabIndex: 4)),
                  );
                },
              ),
              const Divider(),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'AYUDA Y SOPORTE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF6B6E67),
                  letterSpacing: 0.8,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.menu_book_outlined, color: Color(0xFF2C2D2A)),
              title: const Text('Manual de Usuario', style: TextStyle(fontSize: 13)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const UserManualScreen()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline, color: Color(0xFF2C2D2A)),
              title: const Text('Acerca del Sistema', style: TextStyle(fontSize: 13)),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AboutScreen()),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.exit_to_app, color: Color(0xFFB84A39)),
              title: const Text('Cerrar Sesión', style: TextStyle(fontSize: 13, color: Color(0xFFB84A39))),
              onTap: () {
                Navigator.pop(context);
                _cerrarSesion();
              },
            ),
          ],
        ),
      ),
    );
  }
}
