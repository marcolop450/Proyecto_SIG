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

  void _mostrarConfigServidor() {
    final ctrl = TextEditingController(text: ApiService.activeServerUrl);
    String? estadoPrueba;
    bool okPrueba = false;
    bool probando = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => AlertDialog(
          title: const Text('Servidor Compartido', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Dirección IP y puerto de VisorDatosSIG.Web (misma red Wi-Fi que la PC):',
                style: TextStyle(fontSize: 12, color: Color(0xFF575A53)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'Dirección URL',
                  hintText: 'http://192.168.1.14:5000',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                ),
                style: const TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: probando
                      ? null
                      : () async {
                          setDialogState(() {
                            probando = true;
                            estadoPrueba = 'Probando conexión...';
                          });
                          final (ok, msg) = await ApiService.probarServidor(ctrl.text);
                          if (!dialogCtx.mounted) return;
                          setDialogState(() {
                            probando = false;
                            okPrueba = ok;
                            estadoPrueba = msg;
                          });
                        },
                  icon: probando
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.wifi_find, size: 16),
                  label: const Text('Probar conexión', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF2E4636),
                    side: const BorderSide(color: Color(0xFF2E4636)),
                  ),
                ),
              ),
              if (estadoPrueba != null) ...[
                const SizedBox(height: 8),
                Text(
                  estadoPrueba!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: okPrueba ? const Color(0xFF15803D) : const Color(0xFFB84A39),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                ApiService.setBaseUrl(ctrl.text);
                Navigator.pop(ctx);
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Servidor actualizado: ${ApiService.activeServerUrl}'),
                    backgroundColor: const Color(0xFF2E4636),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2E4636),
                foregroundColor: Colors.white,
              ),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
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
      backgroundColor: const Color(0xFFF5F3EC),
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
                  // Cabecera Clara HidroRed Móvil
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF9F5),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFC89D3C), width: 1.5),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          top: -8,
                          right: -8,
                          child: IconButton(
                            icon: const Icon(Icons.settings_ethernet, size: 19, color: Color(0xFF575A53)),
                            tooltip: 'Configurar IP del servidor compartido',
                            onPressed: _mostrarConfigServidor,
                          ),
                        ),
                        Center(
                          child: Column(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2E4636),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: const Color(0xFFC89D3C), width: 1.5),
                                ),
                                child: const Icon(
                                  Icons.water_drop_rounded,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'HidroRed Móvil',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF2C2D2A),
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 3),
                              const Text(
                                'Operaciones de Campo y Catastro',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF4F524C),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: _mostrarConfigServidor,
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: const Color(0xFFDCD8CC)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.dns_outlined, size: 13, color: Color(0xFF2E4636)),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          '${ApiService.activeServerUrl.replaceFirst('http://', '')} · Probar / IP',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF2E4636),
                                            fontWeight: FontWeight.w600,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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
                              backgroundColor: const Color(0xFF2E4636),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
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
                              Icon(Icons.badge_outlined, size: 18, color: Color(0xFF2E4636)),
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
                            badgeColor: const Color(0xFF575A53),
                            icono: Icons.visibility_outlined,
                          ),
                          const SizedBox(height: 8),

                          // Rol 2: Cortador (Pedro)
                          _buildRoleButton(
                            rolTitulo: 'Cortador (Pedro)',
                            usuario: 'Pedro',
                            password: 'Pedro123!',
                            descripcion: 'Bandeja exclusiva de cortes pendientes en campo',
                            badgeColor: const Color(0xFFDC2626),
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
                            badgeColor: const Color(0xFFA86B32),
                            icono: Icons.build_outlined,
                          ),
                          const SizedBox(height: 8),

                          // Rol 5: Administrador
                          _buildRoleButton(
                            rolTitulo: 'Administrador',
                            usuario: 'admin',
                            password: 'Admin123!',
                            descripcion: 'Gestión total, catastro y configuración',
                            badgeColor: const Color(0xFF2E4636),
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
          color: const Color(0xFFFFFFFF),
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
