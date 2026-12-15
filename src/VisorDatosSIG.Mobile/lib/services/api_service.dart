import 'dart:convert';
import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb;
import 'package:http/http.dart' as http;
import 'http_client_factory.dart';
import 'offline_store.dart';
import '../models/asignacion_resumen.dart';
import '../models/inmueble.dart';
import '../models/usuario_session.dart';
import '../models/orden_trabajo.dart';

class ApiService {
  static String _detectInitialBaseUrl() {
    if (kIsWeb) {
      final host = Uri.base.host.isEmpty ? 'localhost' : Uri.base.host;
      return 'http://$host:5000';
    }
    return 'http://192.168.1.14:5000';
  }

  static String _configuredBaseUrl = _detectInitialBaseUrl();
  static String baseUrl = _configuredBaseUrl;
  static final http.Client _client = createHttpClient();
  static String? sessionCookie;
  static UsuarioSession? currentUserSession;
  static bool modoSimulacion = true;
  static bool isOfflineMode = false;
  static int? selectedAsignacionId;
  static String selectedTipoActividad = 'Corte';
  static final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);

  static bool get isAuthenticated => currentUserSession != null;
  static bool get isAdmin => currentUserSession?.isAdmin ?? false;
  static bool get isOperador => currentUserSession?.isOperador ?? false;
  static bool get isCortador => currentUserSession?.isCortador ?? false;
  static bool get isReconectador => currentUserSession?.isReconectador ?? false;
  static bool get isConsultor => currentUserSession?.isConsultor ?? true;
  static String get currentUserName => currentUserSession?.nombre ?? 'Usuario';
  static String get currentRoleName => currentUserSession?.roleDisplayName ?? 'Consultor';
  static String get activeServerUrl => _configuredBaseUrl;

  static void setBaseUrl(String url) {
    final clean = url.trim().replaceAll(RegExp(r'/$'), '');
    if (clean.isNotEmpty) {
      _configuredBaseUrl = clean;
      baseUrl = clean;
    }
  }

  static void logout() {
    currentUserSession = null;
    sessionCookie = null;
    isOfflineMode = false;
    selectedAsignacionId = null;
    selectedTipoActividad = 'Corte';
    baseUrl = _configuredBaseUrl;
  }

  static Future<(bool ok, String detalle)> probarServidor(String url) async {
    final clean = url.trim().replaceAll(RegExp(r'/$'), '');
    if (clean.isEmpty) {
      return (false, 'Ingrese una dirección URL válida.');
    }
    try {
      final res = await _client
          .get(Uri.parse('$clean/api/estadisticas'))
          .timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        setBaseUrl(clean);
        return (true, 'Conexión exitosa con $clean (SQL Server en vivo).');
      }
      return (false, 'El servidor respondió HTTP ${res.statusCode}.');
    } catch (e) {
      return (false, 'No se pudo conectar a $clean. Verifique IP y Wi-Fi.');
    }
  }

  static Future<bool> login(String usuario, String password) async {
    final webHost = Uri.base.host.isEmpty ? 'localhost' : Uri.base.host;
    final urlsToTry = kIsWeb
        ? <String>[
            _configuredBaseUrl,
            'http://$webHost:5000',
            'http://localhost:5000',
            'http://127.0.0.1:5000',
          ]
        : <String>[
            _configuredBaseUrl,
            if (!baseUrl.startsWith('Modo ')) baseUrl,
            'http://192.168.1.14:5000',
            'http://192.168.1.10:5000',
            'http://10.0.2.2:5000',
          ];

    final uniqueUrls = urlsToTry.toSet().toList();
    for (int i = 0; i < uniqueUrls.length; i++) {
      final url = uniqueUrls[i];
      try {
        final timeoutMs = i == 0 ? 4000 : 1800;
        final res = await _client.post(
          Uri.parse('$url/api/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'Usuario': usuario,
            'Password': password,
          }),
        ).timeout(Duration(milliseconds: timeoutMs));

        if (res.statusCode == 200) {
          isOfflineMode = false;
          _configuredBaseUrl = url;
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
          selectedTipoActividad = (isReconectador && !isCortador) ? 'Reconexion' : 'Corte';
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
      final ok = await OfflineStore.cambiarEstadoSuministro(
        codFijo: codFijo,
        nuevoEstado: nuevoEstado,
        motivo: motivo,
        usuario: currentUserSession?.login,
      );
      if (ok) dataVersion.value++;
      return ok;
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
        dataVersion.value++;
        return true;
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        return false;
      }
    } catch (_) {}
    final ok = await OfflineStore.cambiarEstadoSuministro(
      codFijo: codFijo,
      nuevoEstado: nuevoEstado,
      motivo: motivo,
      usuario: currentUserSession?.login,
    );
    if (ok) dataVersion.value++;
    return ok;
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
    int? idAsignacion,
  }) async {
    final user = usuario ?? currentUserSession?.login ?? 'Pedro';
    if (isOfflineMode) {
      if (idAsignacion != null) {
        final det = await OfflineStore.obtenerDetalleAsignacion(
          idAsignacion: idAsignacion,
          usuario: user,
          tipoActividad: tipoActividad,
        );
        if (det != null) {
          return (
            ordenes: det.puntos,
            rutaVial: det.coordenadasRuta,
            distanciaM: det.distanciaTotalM,
          );
        }
      }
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
      final asigParam = idAsignacion != null ? '&idAsignacion=$idAsignacion' : '';
      final res = await _client
          .get(
            Uri.parse(
              '$baseUrl/api/asignaciones/ruta-vial?usuario=${Uri.encodeComponent(user)}&tipo=${Uri.encodeComponent(tipoActividad)}$asigParam',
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
    int? idAsignacion,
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
          'IdAsignacion': idAsignacion,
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
      final res = await OfflineStore.ejecutarOrden(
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
      if (res.$1) dataVersion.value++;
      return res;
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
        dataVersion.value++;
        return (true, msg);
      }
      return (false, msg);
    } catch (_) {
      final res = await OfflineStore.ejecutarOrden(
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
      if (res.$1) dataVersion.value++;
      return res;
    }
  }

  static Future<List<AsignacionResumen>> listarAsignaciones({
    String? usuario,
    String? tipoActividad,
    String? estado,
  }) async {
    final user = usuario ?? currentUserSession?.login ?? 'Pedro';
    if (isOfflineMode) {
      return OfflineStore.listarAsignaciones(usuario: user, tipoActividad: tipoActividad);
    }
    try {
      final params = <String, String>{};
      if (user.isNotEmpty) params['usuario'] = user;
      if (tipoActividad != null && tipoActividad.isNotEmpty) params['tipo'] = tipoActividad;
      if (estado != null && estado.isNotEmpty) params['estado'] = estado;
      final uri = Uri.parse('$baseUrl/api/asignaciones/listar').replace(queryParameters: params);
      final headers = <String, String>{};
      if (!kIsWeb && sessionCookie != null) headers['Cookie'] = sessionCookie!;
      final res = await _client.get(uri, headers: headers).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        return data.map((x) => AsignacionResumen.fromJson(x as Map<String, dynamic>)).toList();
      }
    } catch (_) {}
    return OfflineStore.listarAsignaciones(usuario: user, tipoActividad: tipoActividad);
  }

  static Future<AsignacionDetalle?> obtenerDetalleAsignacion(
    int idAsignacion, {
    String? usuario,
    String tipoActividad = 'Corte',
  }) async {
    if (isOfflineMode) {
      return OfflineStore.obtenerDetalleAsignacion(
        idAsignacion: idAsignacion,
        usuario: usuario ?? currentUserSession?.login,
        tipoActividad: tipoActividad,
      );
    }
    try {
      final headers = <String, String>{};
      if (!kIsWeb && sessionCookie != null) headers['Cookie'] = sessionCookie!;
      final res = await _client
          .get(Uri.parse('$baseUrl/api/asignaciones/$idAsignacion/detalle'), headers: headers)
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(res.body) as Map<String, dynamic>;
        final asig = AsignacionResumen.fromJson(data['asignacion'] as Map<String, dynamic>);
        final rawPuntos = (data['puntos'] as List?) ?? [];
        final puntos = rawPuntos
            .map((x) => OrdenTrabajo.fromJson(x as Map<String, dynamic>, tipoActividad: asig.tipoActividad))
            .toList();
        final rawCoords = (data['coordenadasRuta'] as List?) ?? [];
        final coords = <List<double>>[];
        for (final c in rawCoords) {
          if (c is List && c.length >= 2) {
            coords.add([(c[0] as num).toDouble(), (c[1] as num).toDouble()]);
          }
        }
        return AsignacionDetalle(
          asignacion: asig,
          puntos: puntos,
          coordenadasRuta: coords,
          distanciaTotalM: (data['distanciaTotalM'] as num?)?.toDouble() ?? asig.distanciaTotalM,
        );
      }
    } catch (_) {}
    return OfflineStore.obtenerDetalleAsignacion(
      idAsignacion: idAsignacion,
      usuario: usuario ?? currentUserSession?.login,
      tipoActividad: tipoActividad,
    );
  }

  static Future<(bool success, String mensaje)> iniciarAsignacion(int idAsignacion) async {
    if (isOfflineMode) {
      OfflineStore.iniciarAsignacion(idAsignacion);
      dataVersion.value++;
      return (true, 'Asignación #$idAsignacion marcada En Curso (modo local).');
    }
    try {
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (!kIsWeb && sessionCookie != null) headers['Cookie'] = sessionCookie!;
      final res = await _client
          .post(Uri.parse('$baseUrl/api/asignaciones/$idAsignacion/iniciar'), headers: headers)
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        dataVersion.value++;
        return (true, body['mensaje']?.toString() ?? 'Asignación iniciada.');
      }
    } catch (_) {}
    return (false, 'No se pudo iniciar la asignación en el servidor.');
  }

  static Future<(bool success, String mensaje)> completarAsignacion(
    int idAsignacion, {
    String? observacion,
    String tipoActividad = 'Corte',
  }) async {
    if (isOfflineMode) {
      await OfflineStore.completarAsignacion(
        idAsignacion,
        usuario: currentUserSession?.login,
        tipoActividad: tipoActividad,
      );
      dataVersion.value++;
      return (true, 'Asignación #$idAsignacion completada en modo local.');
    }
    try {
      final headers = <String, String>{'Content-Type': 'application/json'};
      if (!kIsWeb && sessionCookie != null) headers['Cookie'] = sessionCookie!;
      final res = await _client
          .post(
            Uri.parse('$baseUrl/api/asignaciones/$idAsignacion/completar'),
            headers: headers,
            body: jsonEncode({'Observacion': observacion ?? 'Completada desde HidroRed Móvil'}),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        dataVersion.value++;
        return (true, body['mensaje']?.toString() ?? 'Asignación completada.');
      }
    } catch (_) {}
    return (false, 'No se pudo completar la asignación en el servidor.');
  }
}
