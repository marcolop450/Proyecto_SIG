import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'http_client_factory.dart';
import 'offline_store.dart';
import '../models/inmueble.dart';
import '../models/usuario_session.dart';
import '../models/orden_trabajo.dart';

class ApiService {
  static String baseUrl = kIsWeb ? 'http://localhost:5000' : 'http://192.168.1.10:5000';
  static final http.Client _client = createHttpClient();
  static String? sessionCookie;
  static UsuarioSession? currentUserSession;
  static bool modoSimulacion = true;
  static bool isOfflineMode = false;

  static bool get isAuthenticated => currentUserSession != null;
  static bool get isAdmin => currentUserSession?.isAdmin ?? false;
  static bool get isOperador => currentUserSession?.isOperador ?? false;
  static bool get isCortador => currentUserSession?.isCortador ?? false;
  static bool get isReconectador => currentUserSession?.isReconectador ?? false;
  static bool get isConsultor => currentUserSession?.isConsultor ?? true;
  static String get currentUserName => currentUserSession?.nombre ?? 'Usuario';
  static String get currentRoleName => currentUserSession?.roleDisplayName ?? 'Consultor';

  static void setBaseUrl(String url) {
    baseUrl = url.trim().replaceAll(RegExp(r'/$'), '');
  }

  static void logout() {
    currentUserSession = null;
    sessionCookie = null;
    isOfflineMode = false;
    baseUrl = kIsWeb ? 'http://localhost:5000' : 'http://192.168.1.10:5000';
  }

  static Future<bool> login(String usuario, String password) async {
    final urlsToTry = kIsWeb
        ? <String>[
            'http://localhost:5000',
            'http://127.0.0.1:5000',
          ]
        : <String>[
            if (!baseUrl.startsWith('Modo ')) baseUrl,
            'http://192.168.1.10:5000',
            'http://10.0.2.2:5000',
          ];

    for (final url in urlsToTry.toSet()) {
      try {
        final res = await _client.post(
          Uri.parse('$url/api/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'Usuario': usuario,
            'Password': password,
          }),
        ).timeout(const Duration(milliseconds: 1500));

        if (res.statusCode == 200) {
          isOfflineMode = false;
          baseUrl = url;
          final rawCookies = res.headers['set-cookie'];
          if (rawCookies != null && rawCookies.isNotEmpty) {
            sessionCookie = rawCookies.split(';').first.trim();
          }

          final data = jsonDecode(res.body);
          if (data is Map<String, dynamic> && data['usuario'] != null) {
            currentUserSession = UsuarioSession.fromJson(
              data['usuario'] as Map<String, dynamic>,
            );
          } else {
            currentUserSession = UsuarioSession(
              idUsuario: 1,
              login: usuario,
              nombre: usuario,
              roles: [
                usuario.toLowerCase() == 'admin'
                    ? 'Administrador'
                    : (usuario.toLowerCase() == 'operador' ? 'Operador' : 'Consultor')
              ],
            );
          }
          return true;
        }
        if (res.statusCode == 401 || res.statusCode == 403) {
          return false;
        }
      } catch (_) {
        // Sin conexión con este host; continuar o activar modo autónomo
      }
    }

    // Respaldo autónomo completo con datos embebidos (APK independiente sin servidor)
    final offlineSession = await OfflineStore.authenticate(usuario, password);
    if (offlineSession != null) {
      isOfflineMode = true;
      baseUrl = 'Modo Autónomo Local (Datos Embebidos)';
      currentUserSession = offlineSession;
      return true;
    }

    return false;
  }

  static Future<http.Response> getWithSession(String path) async {
    if (isOfflineMode) {
      return OfflineStore.getAdminResponse(path);
    }
    try {
      final headers = <String, String>{};
      if (!kIsWeb && sessionCookie != null) {
        headers['Cookie'] = sessionCookie!;
      }
      final res = await _client
          .get(Uri.parse('$baseUrl$path'), headers: headers)
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) return res;
    } catch (_) {}
    return OfflineStore.getAdminResponse(path);
  }

  static Future<List<Inmueble>> buscarInmuebles({
    String? texto,
    String? uv,
    String? mza,
    String? lote,
    String? tipoPredio = 'TODOS',
  }) async {
    if (isOfflineMode) {
      return OfflineStore.buscarInmuebles(
        texto: texto,
        uv: uv,
        mza: mza,
        lote: lote,
        tipoPredio: tipoPredio,
      );
    }
    try {
      final params = <String, String>{};
      if (texto != null && texto.trim().isNotEmpty) params['texto'] = texto.trim();
      if (uv != null && uv.trim().isNotEmpty) params['uv'] = uv.trim();
      if (mza != null && mza.trim().isNotEmpty) params['mza'] = mza.trim();
      if (lote != null && lote.trim().isNotEmpty) params['lote'] = lote.trim();
      if (tipoPredio != null && tipoPredio.isNotEmpty) params['tipoPredio'] = tipoPredio;

      final uri = Uri.parse('$baseUrl/api/busqueda').replace(queryParameters: params);
      final headers = <String, String>{};
      if (!kIsWeb && sessionCookie != null) {
        headers['Cookie'] = sessionCookie!;
      }

      final res = await _client.get(uri, headers: headers).timeout(const Duration(seconds: 20));

      if (res.statusCode == 200) {
        final List<dynamic> data = jsonDecode(res.body);
        return data.map((item) => Inmueble.fromJson(item as Map<String, dynamic>)).toList();
      }
    } catch (_) {}

    return OfflineStore.buscarInmuebles(
      texto: texto,
      uv: uv,
      mza: mza,
      lote: lote,
      tipoPredio: tipoPredio,
    );
  }

  static Future<Map<String, dynamic>?> obtenerEstadisticas() async {
    if (isOfflineMode) {
      return OfflineStore.obtenerEstadisticas();
    }
    try {
      final headers = <String, String>{};
      if (!kIsWeb && sessionCookie != null) {
        headers['Cookie'] = sessionCookie!;
      }
      final res = await _client.get(
        Uri.parse('$baseUrl/api/estadisticas'),
        headers: headers,
      ).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return OfflineStore.obtenerEstadisticas();
  }

  static Future<bool> cambiarEstadoSuministro({
    required int codFijo,
    required int nuevoEstado,
    String? motivo,
  }) async {
    if (isOfflineMode) {
      return OfflineStore.cambiarEstadoSuministro(
        codFijo: codFijo,
        nuevoEstado: nuevoEstado,
        motivo: motivo,
        usuario: currentUserSession?.login,
      );
    }
    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };
      if (!kIsWeb && sessionCookie != null) {
        headers['Cookie'] = sessionCookie!;
      }

      final res = await _client.post(
        Uri.parse('$baseUrl/api/suministros/cambiar-estado'),
        headers: headers,
        body: jsonEncode({
          'CodFijo': codFijo,
          'NuevoEstado': nuevoEstado,
          'Motivo': motivo ?? 'Actualización remota desde HidroRed Móvil',
        }),
      ).timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        return true;
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        return false;
      }
    } catch (_) {}
    return OfflineStore.cambiarEstadoSuministro(
      codFijo: codFijo,
      nuevoEstado: nuevoEstado,
      motivo: motivo,
      usuario: currentUserSession?.login,
    );
  }

  static Future<List<OrdenTrabajo>> obtenerCortesPendientes({
    String? usuario,
    String tipoActividad = 'Corte',
  }) async {
    final user = usuario ?? currentUserSession?.login ?? 'Pedro';
    if (isOfflineMode) {
      return OfflineStore.obtenerCortesPendientes(
        usuario: user,
        tipoActividad: tipoActividad,
      );
    }
    final headers = <String, String>{};
    if (!kIsWeb && sessionCookie != null) {
      headers['Cookie'] = sessionCookie!;
    }

    try {
      final res = await _client
          .get(
            Uri.parse(
              '$baseUrl/api/asignaciones/pendientes?usuario=${Uri.encodeComponent(user)}&tipo=${Uri.encodeComponent(tipoActividad)}',
            ),
            headers: headers,
          )
          .timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        return data
            .map((x) => OrdenTrabajo.fromJson(x as Map<String, dynamic>, tipoActividad: tipoActividad))
            .toList();
      }
    } catch (_) {}

    return OfflineStore.obtenerCortesPendientes(
      usuario: user,
      tipoActividad: tipoActividad,
    );
  }

  static Future<({List<OrdenTrabajo> ordenes, List<List<double>> rutaVial, double distanciaM})> obtenerRutaVialPendiente({
    String? usuario,
    String tipoActividad = 'Corte',
  }) async {
    final user = usuario ?? currentUserSession?.login ?? 'Pedro';
    if (isOfflineMode) {
      return OfflineStore.obtenerRutaVialPendiente(
        usuario: user,
        tipoActividad: tipoActividad,
      );
    }
    final headers = <String, String>{};
    if (!kIsWeb && sessionCookie != null) {
      headers['Cookie'] = sessionCookie!;
    }

    try {
      final res = await _client
          .get(
            Uri.parse(
              '$baseUrl/api/asignaciones/ruta-vial?usuario=${Uri.encodeComponent(user)}&tipo=${Uri.encodeComponent(tipoActividad)}',
            ),
            headers: headers,
          )
          .timeout(const Duration(seconds: 8));

      if (res.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(res.body) as Map<String, dynamic>;
        final List rawPuntos = (data['puntos'] as List?) ?? [];
        final ordenes = rawPuntos
            .map((x) => OrdenTrabajo.fromJson(x as Map<String, dynamic>, tipoActividad: tipoActividad))
            .toList();

        final List rawCoords = (data['coordenadasRuta'] as List?) ?? [];
        final rutaVial = <List<double>>[];
        for (final c in rawCoords) {
          if (c is List && c.length >= 2) {
            rutaVial.add([(c[0] as num).toDouble(), (c[1] as num).toDouble()]);
          }
        }

        final distM = (data['distanciaTotalM'] as num?)?.toDouble() ?? 0.0;
        return (ordenes: ordenes, rutaVial: rutaVial, distanciaM: distM);
      }
    } catch (_) {}

    return OfflineStore.obtenerRutaVialPendiente(
      usuario: user,
      tipoActividad: tipoActividad,
    );
  }

  static Future<bool> enviarTelemetriaGps({
    required String usuario,
    required double lat,
    required double lon,
    required double velocidad,
    required double rumbo,
    required double precision,
    String? estado,
  }) async {
    if (isOfflineMode) return true;
    try {
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (!kIsWeb && sessionCookie != null) {
        headers['Cookie'] = sessionCookie!;
      }
      final res = await _client.post(
        Uri.parse('$baseUrl/api/monitoreo/posicion'),
        headers: headers,
        body: jsonEncode({
          'Usuario': usuario,
          'Latitud': lat,
          'Longitud': lon,
          'Velocidad': velocidad,
          'Rumbo': rumbo,
          'Precision': precision,
          'Estado': estado ?? 'En recorrido',
        }),
      ).timeout(const Duration(seconds: 4));
      return res.statusCode == 200;
    } catch (_) {
      return true;
    }
  }

  static Future<(bool success, String mensaje)> ejecutarOrdenCorte({
    required int idDetalle,
    required int codFijo,
    required String estadoOrden,
    int? lecturaMedidor,
    String? observacion,
    required double latitudGPS,
    required double longitudGPS,
    double? precisionGPS,
    List<String>? fotosBase64,
  }) async {
    if (isOfflineMode) {
      return OfflineStore.ejecutarOrden(
        idDetalle: idDetalle,
        codFijo: codFijo,
        estadoOrden: estadoOrden,
        lecturaMedidor: lecturaMedidor,
        observacion: observacion,
        latitudGPS: latitudGPS,
        longitudGPS: longitudGPS,
        precisionGPS: precisionGPS,
        fotosBase64: fotosBase64,
        usuario: currentUserSession?.login,
      );
    }
    try {
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (!kIsWeb && sessionCookie != null) {
        headers['Cookie'] = sessionCookie!;
      }
      final res = await _client.post(
        Uri.parse('$baseUrl/api/ordenes/ejecutar'),
        headers: headers,
        body: jsonEncode({
          'IdDetalle': idDetalle,
          'CodFijo': codFijo,
          'EstadoOrden': estadoOrden,
          'LecturaMedidor': lecturaMedidor,
          'Observacion': observacion,
          'LatitudGPS': latitudGPS,
          'LongitudGPS': longitudGPS,
          'PrecisionGPS': precisionGPS ?? 4.0,
          'FotografiasBase64': fotosBase64 ?? [],
        }),
      ).timeout(const Duration(seconds: 8));

      final body = res.body.isNotEmpty ? jsonDecode(res.body) : null;
      final msg = body is Map && body['mensaje'] != null
          ? body['mensaje'].toString()
          : (res.statusCode == 200
              ? 'Orden registrada correctamente.'
              : 'Error HTTP ${res.statusCode} al registrar la orden.');
      if (res.statusCode == 200) {
        return (true, msg);
      }
      return (false, msg);
    } catch (_) {
      return OfflineStore.ejecutarOrden(
        idDetalle: idDetalle,
        codFijo: codFijo,
        estadoOrden: estadoOrden,
        lecturaMedidor: lecturaMedidor,
        observacion: observacion,
        latitudGPS: latitudGPS,
        longitudGPS: longitudGPS,
        precisionGPS: precisionGPS,
        fotosBase64: fotosBase64,
        usuario: currentUserSession?.login,
      );
    }
  }
}
