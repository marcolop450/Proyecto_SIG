import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _editarServidor() {
    final ctrl = TextEditingController(text: ApiService.activeServerUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Servidor Compartido', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: 'URL del Servidor Web',
            hintText: 'http://192.168.1.10:5000',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              ApiService.setBaseUrl(ctrl.text);
              Navigator.pop(ctx);
              setState(() {});
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2E4636), foregroundColor: Colors.white),
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
  }

  void _cerrarSesion(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar Sesión', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: const Text('¿Está seguro de que desea salir del sistema HidroRed Móvil?'),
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
    final login = session?.login ?? 'usuario';
    final rolNombre = session?.roleDisplayName ?? 'Consultor Territorial';
    final isAdmin = session?.isAdmin ?? false;
    final isOperador = session?.isOperador ?? false;

    final Color roleColor = isAdmin
        ? const Color(0xFFB45309)
        : (isOperador ? const Color(0xFF1F382B) : const Color(0xFF4F524C));

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EC),
      appBar: AppBar(
        title: const Text('Perfil de Usuario'),
        backgroundColor: const Color(0xFF2E4636),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cabecera de Identidad
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFDCD8CC)),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: roleColor.withValues(alpha: 0.15),
                    child: Text(
                      nombre.isNotEmpty ? nombre.substring(0, 1).toUpperCase() : 'U',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                        color: roleColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2C2D2A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Identificador: @$login',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF6B6E67)),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: roleColor,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      rolNombre.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Permisos del Rol
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: const BorderSide(color: Color(0xFFDCD8CC)),
              ),
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Atribuciones y Permisos del Perfil',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C2D2A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session?.roleDescription ?? '',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                    ),
                    const Divider(height: 20),
                    _buildPermisoRow(
                      'Visor Cartográfico y Capas WMS',
                      'Habilitado para consulta general',
                      true,
                    ),
                    _buildPermisoRow(
                      'Padrón Catastral y Búsqueda Territorial',
                      'Acceso al universo de 15.280 lotes y 6.271 medidores',
                      true,
                    ),
                    _buildPermisoRow(
                      'Modificación de Estado de Suministros',
                      isAdmin || isOperador
                          ? 'Autorizado para corte y reconexión en campo'
                          : 'Denegado (Modo Solo Lectura)',
                      isAdmin || isOperador,
                    ),
                    _buildPermisoRow(
                      'Registro de Auditoría Operativa',
                      isAdmin || isOperador ? 'Vinculado a firma de usuario' : 'No aplicable',
                      isAdmin || isOperador,
                    ),
                    _buildPermisoRow(
                      'Configuración y Administración General',
                      isAdmin ? 'Acceso total concedido' : 'Restringido al Administrador',
                      isAdmin,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Parámetros Técnicos y Seguridad
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: const BorderSide(color: Color(0xFFDCD8CC)),
              ),
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Seguridad y Conexión de Datos',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C2D2A),
                      ),
                    ),
                    const Divider(height: 16),
                    _buildInfoTecnica(
                      'Estado de Datos:',
                      ApiService.isOfflineMode ? 'Modo Local Autónomo' : 'En línea - SQL Server Compartido',
                    ),
                    _buildInfoTecnica('Criptografía:', 'PBKDF2 SHA-256 (100.000 iteraciones)'),
                    _buildInfoTecnica('Sistema de Referencia:', 'WGS 84 (EPSG:4326)'),
                    _buildInfoTecnica('Endpoint Activo:', ApiService.baseUrl),
                    _buildInfoTecnica('Municipio:', 'San Ignacio de Velasco, Santa Cruz'),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        onPressed: _editarServidor,
                        icon: const Icon(Icons.settings_ethernet, size: 15),
                        label: const Text('Configurar IP del Servidor', style: TextStyle(fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2E4636),
                          side: const BorderSide(color: Color(0xFF2E4636)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Botón Cerrar Sesión
            ElevatedButton.icon(
              onPressed: () => _cerrarSesion(context),
              icon: const Icon(Icons.exit_to_app, size: 18),
              label: const Text('Cerrar Sesión'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFFFFF),
                foregroundColor: const Color(0xFFB84A39),
                elevation: 0,
                side: const BorderSide(color: Color(0xFFC9C5B9)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPermisoRow(String titulo, String detalle, bool permitido) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            permitido ? Icons.check_circle_outline : Icons.cancel_outlined,
            size: 16,
            color: permitido ? const Color(0xFF2E4636) : const Color(0xFFB84A39),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: permitido ? const Color(0xFF2C2D2A) : const Color(0xFF8C9086),
                  ),
                ),
                Text(
                  detalle,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTecnica(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67))),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF2C2D2A)),
            ),
          ),
        ],
      ),
    );
  }
}
