import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userController = TextEditingController(text: 'admin');
  final _passController = TextEditingController(text: 'Admin123!');
  bool _obscurePassword = true;
  bool _loading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _userController.dispose();
    _passController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin({String? usuario, String? password}) async {
    final user = usuario ?? _userController.text.trim();
    final pass = password ?? _passController.text;

    if (user.isEmpty || pass.isEmpty) {
      setState(() {
        _errorMessage = 'Por favor ingrese usuario y contraseña.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final ok = await ApiService.login(user, pass);

    if (!mounted) return;

    setState(() {
      _loading = false;
    });

    if (ok) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } else {
      setState(() {
        _errorMessage = 'Credenciales no válidas o el servidor no responde.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Escudo / Cabecera Institucional
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F6856),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x1A000000),
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.grid_view_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'GeoIT Operaciones',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Operaciones móviles',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFE2E7D8),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tarjeta Principal de Formulario
                  Card(
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: Color(0xFFDCD8CC)),
                    ),
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Ingreso al Sistema',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2C2D2A),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Ingrese sus credenciales de usuario asignadas.',
                            style: TextStyle(fontSize: 12, color: Color(0xFF6B6E67)),
                          ),
                          const SizedBox(height: 16),

                          if (_errorMessage != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFDF0ED),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: const Color(0xFFB84A39)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.error_outline, size: 16, color: Color(0xFFB84A39)),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: const TextStyle(
                                        color: Color(0xFFB84A39),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],

                          // Campo Usuario
                          TextField(
                            controller: _userController,
                            decoration: const InputDecoration(
                              labelText: 'Usuario',
                              prefixIcon: Icon(Icons.person_outline, size: 20),
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 12),

                          // Campo Contraseña
                          TextField(
                            controller: _passController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Contraseña',
                              prefixIcon: const Icon(Icons.lock_outline, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword ? Icons.visibility_off : Icons.visibility,
                                  size: 18,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                              ),
                              border: const OutlineInputBorder(),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                            style: const TextStyle(fontSize: 13),
                          ),

                          const SizedBox(height: 18),

                          // Botón Iniciar Sesión
                          ElevatedButton(
                            onPressed: _loading ? null : () => _handleLogin(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F6856),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              elevation: 0,
                            ),
                            child: _loading
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Iniciar Sesión',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Sección: Acceso Rápido por Rol (Igual que en la Web)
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
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.badge_outlined, size: 18, color: Color(0xFF0F6856)),
                              SizedBox(width: 8),
                              Text(
                                'Acceso Rápido por Rol',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2C2D2A),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Seleccione un perfil para ingresar directamente con sus permisos asignados.',
                            style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                          ),
                          const SizedBox(height: 12),

                          // Rol 1: Consultor
                          _buildRoleButton(
                            rolTitulo: 'Consultor',
                            usuario: 'consultor',
                            password: 'Admin123!',
                            descripcion: 'Dashboard, visor y consultas en solo lectura',
                            badgeColor: const Color(0xFF475569),
                            icono: Icons.visibility_outlined,
                          ),
                          const SizedBox(height: 8),

                          // Rol 2: Cortador (Pedro)
                          _buildRoleButton(
                            rolTitulo: 'Cortador (Pedro)',
                            usuario: 'Pedro',
                            password: 'Pedro123!',
                            descripcion: 'Bandeja exclusiva de cortes pendientes en campo',
                            badgeColor: const Color(0xFFC62828),
                            icono: Icons.content_cut_outlined,
                          ),
                          const SizedBox(height: 8),

                          // Rol 3: Reconectador (Juan)
                          _buildRoleButton(
                            rolTitulo: 'Reconectador (Juan)',
                            usuario: 'Juan',
                            password: 'Juan123!',
                            descripcion: 'Bandeja exclusiva de reconexiones en campo',
                            badgeColor: const Color(0xFF7C3AED),
                            icono: Icons.autorenew_outlined,
                          ),
                          const SizedBox(height: 8),

                          // Rol 4: Operador
                          _buildRoleButton(
                            rolTitulo: 'Operador SIG',
                            usuario: 'operador',
                            password: 'Admin123!',
                            descripcion: 'Cortes, reconexiones y control territorial',
                            badgeColor: const Color(0xFF0F6856),
                            icono: Icons.build_outlined,
                          ),
                          const SizedBox(height: 8),

                          // Rol 5: Administrador
                          _buildRoleButton(
                            rolTitulo: 'Administrador',
                            usuario: 'admin',
                            password: 'Admin123!',
                            descripcion: 'Gestión total, catastro y configuración',
                            badgeColor: const Color(0xFFB45309),
                            icono: Icons.admin_panel_settings_outlined,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Pie de Página Institucional Académico
                  const Text(
                    'UAGRM · FICCT · INF442 Sistemas de Información Geográfica\nSemestre 2 - 2026 · Docente: Ing. PEREZ FERREIRA UBALDO',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF8C9086),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleButton({
    required String rolTitulo,
    required String usuario,
    required String password,
    required String descripcion,
    required Color badgeColor,
    required IconData icono,
  }) {
    return InkWell(
      onTap: _loading
          ? null
          : () {
              _userController.text = usuario;
              _passController.text = password;
              _handleLogin(usuario: usuario, password: password);
            },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF9F5),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: const Color(0xFFE5E2D8)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icono, color: badgeColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        rolTitulo,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: badgeColor,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          usuario,
                          style: TextStyle(
                            fontSize: 10,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.w600,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    descripcion,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 13, color: Color(0xFFA5A89E)),
          ],
        ),
      ),
    );
  }
}
