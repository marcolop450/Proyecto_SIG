class UsuarioSession {
  final int idUsuario;
  final String login;
  final String nombre;
  final List<String> roles;
  final List<Map<String, dynamic>> permisosMenu;

  UsuarioSession({
    required this.idUsuario,
    required this.login,
    required this.nombre,
    required this.roles,
    this.permisosMenu = const [],
  });

  bool get isAdmin => roles.any((r) => r.toLowerCase().contains('admin'));
  bool get isOperador => roles.any((r) => r.toLowerCase().contains('operador'));
  bool get isConsultor =>
      roles.any((r) => r.toLowerCase().contains('consultor')) || (!isAdmin && !isOperador);

  String get roleDisplayName {
    if (isAdmin) return 'Administrador';
    if (isOperador) return 'Operador de Campo';
    return 'Consultor Territorial';
  }

  String get roleDescription {
    if (isAdmin) {
      return 'Acceso total al sistema, catastro, suministros y configuración.';
    }
    if (isOperador) {
      return 'Gestión operativa en campo, cortes, reconexiones y estados.';
    }
    return 'Consulta de padrón territorial y visor cartográfico en modo lectura.';
  }

  factory UsuarioSession.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final List<String> parsedRoles = [];
    if (rawRoles is List) {
      for (final r in rawRoles) {
        if (r != null) parsedRoles.add(r.toString());
      }
    }

    final rawMenu = json['permisosMenu'];
    final List<Map<String, dynamic>> parsedMenu = [];
    if (rawMenu is List) {
      for (final m in rawMenu) {
        if (m is Map<String, dynamic>) parsedMenu.add(m);
      }
    }

    return UsuarioSession(
      idUsuario: json['idUsuario'] as int? ?? 0,
      login: json['login'] as String? ?? '',
      nombre: json['nombre'] as String? ?? 'Usuario',
      roles: parsedRoles,
      permisosMenu: parsedMenu,
    );
  }
}
