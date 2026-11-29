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

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  String _filtroConsultas = 'TODOS';
  String? _queryConsultas;

  void _handleNavigate(int tabIndex, {String? filtro, String? query}) {
    setState(() {
      _currentIndex = tabIndex;
      if (filtro != null) _filtroConsultas = filtro;
      if (query != null) _queryConsultas = query;
    });
  }

  void _cerrarSesion() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar Sesión', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('¿Está seguro de que desea salir del sistema VisorDatosSIG Móvil?'),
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

    final Color roleColor = isAdmin
        ? const Color(0xFFB45309)
        : (isOperador ? const Color(0xFF1E40AF) : const Color(0xFF475569));

    final screens = [
      const CortesPendientesScreen(),
      const MapScreen(),
      SearchScreen(
        key: ValueKey('$_filtroConsultas-$_queryConsultas'),
        initialTipoPredio: _filtroConsultas,
        initialQuery: _queryConsultas,
      ),
      DashboardScreen(onNavigate: _handleNavigate),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() {
            _currentIndex = idx;
            if (idx != 2) {
              _filtroConsultas = 'TODOS';
              _queryConsultas = null;
            }
          });
        },
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFF0F6856).withValues(alpha: 0.12),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment, color: Color(0xFF0F6856)),
            label: 'Órdenes',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map, color: Color(0xFF0F6856)),
            label: 'Visor',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_outlined),
            selectedIcon: Icon(Icons.search, color: Color(0xFF0F6856)),
            label: 'Consultas',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart, color: Color(0xFF0F6856)),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: Color(0xFF0F6856)),
            label: 'Perfil',
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: const Color(0xFFF4F7F6),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: Color(0xFF0F6856)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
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
                              style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: roleColor,
                                borderRadius: BorderRadius.circular(3),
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
                    'GeoIT Operaciones',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'Operaciones Móviles · EPSG:4326',
                    style: TextStyle(color: Color(0xFFD1FAE5), fontSize: 10),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.assignment_outlined, color: Color(0xFF0F6856)),
              title: const Text('Bandeja de Órdenes Pendientes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              selected: _currentIndex == 0,
              onTap: () {
                Navigator.pop(context);
                setState(() => _currentIndex = 0);
              },
            ),
            ListTile(
              leading: const Icon(Icons.map_outlined, color: Color(0xFF1E293B)),
              title: const Text('Visor Cartográfico', style: TextStyle(fontSize: 13)),
              selected: _currentIndex == 1,
              onTap: () {
                Navigator.pop(context);
                setState(() => _currentIndex = 1);
              },
            ),
            ListTile(
              leading: const Icon(Icons.search, color: Color(0xFF1E293B)),
              title: const Text('Consultas y Padrón', style: TextStyle(fontSize: 13)),
              selected: _currentIndex == 2,
              onTap: () {
                Navigator.pop(context);
                setState(() => _currentIndex = 2);
              },
            ),
            ListTile(
              leading: const Icon(Icons.bar_chart_outlined, color: Color(0xFF1E293B)),
              title: const Text('Dashboard Estadístico', style: TextStyle(fontSize: 13)),
              selected: _currentIndex == 3,
              onTap: () {
                Navigator.pop(context);
                setState(() => _currentIndex = 3);
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_outline, color: Color(0xFF1E293B)),
              title: const Text('Perfil y Permisos del Usuario', style: TextStyle(fontSize: 13)),
              selected: _currentIndex == 4,
              onTap: () {
                Navigator.pop(context);
                setState(() => _currentIndex = 4);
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
