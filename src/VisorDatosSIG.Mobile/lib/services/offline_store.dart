import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../models/inmueble.dart';
import '../models/orden_trabajo.dart';
import '../models/usuario_session.dart';

class OfflineStore {
  static bool _loaded = false;
  static Future<void>? _loadingFuture;

  static List<Map<String, dynamic>> _suministros = [];
  static List<Inmueble> _baldios = [];
  static Map<String, dynamic> _estadisticas = {};
  static List<Map<String, dynamic>> _usuarios = [];
  static List<Map<String, dynamic>> _roles = [];
  static List<Map<String, dynamic>> _bitacora = [];
  static Map<String, Map<String, dynamic>> _rutas = {};
  static final Set<int> _ordenesCompletadas = {};

  static Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    _loadingFuture ??= _loadInternal();
    return _loadingFuture!;
  }

  static Future<void> _loadInternal() async {
    final sumStr = await rootBundle.loadString('assets/offline/suministros.json');
    final balStr = await rootBundle.loadString('assets/offline/baldios.json');
    final opeStr = await rootBundle.loadString('assets/offline/operaciones.json');

    final List<dynamic> rawSum = jsonDecode(sumStr) as List<dynamic>;
    _suministros = rawSum.map((e) => Map<String, dynamic>.from(e as Map)).toList();

    final List<dynamic> rawBal = jsonDecode(balStr) as List<dynamic>;
    _baldios = rawBal.map((e) {
      final arr = e as List<dynamic>;
      return Inmueble(
        idLote: (arr[0] as num?)?.toInt() ?? 0,
        idCodigo: null,
        codFijo: null,
        nombre: 'Terreno Baldío / Sin Suministro',
        estado: 0,
        tieneSuministro: false,
        estadoDesc: 'Sin Suministro',
        fechaCambioEstado: null,
        uv: (arr[2]?.toString().trim().isNotEmpty ?? false) ? arr[2].toString().trim() : 'S/UV',
        mza: (arr[3]?.toString().trim().isNotEmpty ?? false) ? arr[3].toString().trim() : 'S/MZA',
        lote: (arr[1]?.toString().trim().isNotEmpty ?? false) ? arr[1].toString().trim() : 'S/L',
        latitud: (arr[4] as num?)?.toDouble(),
        longitud: (arr[5] as num?)?.toDouble(),
      );
    }).toList();

    final Map<String, dynamic> ope = jsonDecode(opeStr) as Map<String, dynamic>;
    _estadisticas = Map<String, dynamic>.from((ope['estadisticas'] as Map?) ?? {});
    _usuarios = ((ope['usuarios'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    _roles = ((ope['roles'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    _bitacora = ((ope['bitacora'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    final rawRutas = (ope['rutas'] as Map?) ?? {};
    _rutas = {};
    rawRutas.forEach((k, v) {
      if (v is Map) {
        _rutas[k.toString()] = Map<String, dynamic>.from(v);
      }
    });

    _loaded = true;
  }

  static Future<UsuarioSession?> authenticate(String usuario, String password) async {
    await ensureLoaded();
    final u = usuario.trim().toLowerCase();
    final p = password;

    if (u == 'admin' && p == 'Admin123!') {
      return UsuarioSession(
        idUsuario: 1,
        login: 'admin',
        nombre: 'Administrador SIG',
        roles: ['Administrador'],
      );
    }
    if (u == 'operador' && p == 'Admin123!') {
      return UsuarioSession(
        idUsuario: 2,
        login: 'operador',
        nombre: 'Operador Planificador',
        roles: ['Operador'],
      );
    }
    if (u == 'pedro' && p == 'Pedro123!') {
      return UsuarioSession(
        idUsuario: 4,
        login: 'Pedro',
        nombre: 'Pedro (Cortador)',
        roles: ['Cortador'],
      );
    }
    if (u == 'juan' && p == 'Juan123!') {
      return UsuarioSession(
        idUsuario: 5,
        login: 'Juan',
        nombre: 'Juan (Reconectador)',
        roles: ['Reconexion', 'Lecturador'],
      );
    }
    if (u == 'consultor' && p == 'Admin123!') {
      return UsuarioSession(
        idUsuario: 3,
        login: 'consultor',
        nombre: 'Consultor Territorial',
        roles: ['Consultor'],
      );
    }
    return null;
  }

  static Future<Map<String, dynamic>> obtenerEstadisticas() async {
    await ensureLoaded();
    int normal = 0;
    int paraCorte = 0;
    int cortado = 0;
    int bajaParcial = 0;
    int bajaTotal = 0;

    for (final s in _suministros) {
      final est = (s['estado'] as num?)?.toInt() ?? 1;
      if (est == 1) {
        normal++;
      } else if (est == 2) {
        paraCorte++;
      } else if (est == 3) {
        cortado++;
      } else if (est == 4) {
        bajaParcial++;
      } else if (est == 5) {
        bajaTotal++;
      }
    }

    return {
      'totalManzanas': _estadisticas['totalManzanas'] ?? 863,
      'totalLotes': _estadisticas['totalLotes'] ?? 15280,
      'totalCodigosFijos': _suministros.isNotEmpty ? _suministros.length : (_estadisticas['totalCodigosFijos'] ?? 6271),
      'totalVias': _estadisticas['totalVias'] ?? 578,
      'normal': normal,
      'paraCorte': paraCorte,
      'cortado': cortado,
      'bajaParcial': bajaParcial,
      'bajaTotal': bajaTotal,
    };
  }

  static Inmueble _mapSuministroToInmueble(Map<String, dynamic> s) {
    final est = (s['estado'] as num?)?.toInt() ?? 1;
    return Inmueble(
      idLote: (s['idLote'] as num?)?.toInt() ?? 0,
      idCodigo: (s['idCodigo'] as num?)?.toInt(),
      codFijo: (s['codFijo'] as num?)?.toInt(),
      nombre: (s['nombre']?.toString().trim().isNotEmpty ?? false)
          ? s['nombre'].toString().trim()
          : 'Suministro Registrado',
      estado: est,
      tieneSuministro: true,
      estadoDesc: s['estadoDesc']?.toString() ?? _descEstado(est),
      fechaCambioEstado: s['fechaCambioEstado']?.toString(),
      uv: (s['uv']?.toString().trim().isNotEmpty ?? false) ? s['uv'].toString().trim() : 'S/UV',
      mza: (s['mza']?.toString().trim().isNotEmpty ?? false) ? s['mza'].toString().trim() : 'S/MZA',
      lote: (s['nroLote']?.toString().trim().isNotEmpty ?? false) ? s['nroLote'].toString().trim() : 'S/L',
      latitud: (s['latitud'] as num?)?.toDouble(),
      longitud: (s['longitud'] as num?)?.toDouble(),
    );
  }

  static String _descEstado(int est) {
    switch (est) {
      case 0:
        return 'Sin Suministro';
      case 1:
        return 'Normal';
      case 2:
        return 'Para Corte';
      case 3:
        return 'Cortado';
      case 4:
        return 'Baja Parcial';
      case 5:
        return 'Baja Total';
      default:
        return 'Otro';
    }
  }

  static Future<List<Inmueble>> buscarInmuebles({
    String? texto,
    String? uv,
    String? mza,
    String? lote,
    String? tipoPredio = 'TODOS',
  }) async {
    await ensureLoaded();

    final tipo = (tipoPredio ?? 'TODOS').trim().toUpperCase();
    final tTrim = texto?.trim() ?? '';
    final tLow = tTrim.toLowerCase();
    final uvLow = uv?.trim().toLowerCase() ?? '';
    final mzaLow = mza?.trim().toLowerCase() ?? '';
    final loteLow = lote?.trim().toLowerCase() ?? '';

    final int? exactCodFijo =
        (tTrim.isNotEmpty && RegExp(r'^\d+$').hasMatch(tTrim)) ? int.tryParse(tTrim) : null;

    final List<Inmueble> pool = [];

    if (tipo != 'SIN_SUMINISTRO') {
      for (final s in _suministros) {
        final est = (s['estado'] as num?)?.toInt() ?? 1;
        if (tipo == 'PARA_CORTE' && est != 2) continue;
        if (tipo == 'CORTADO' && est != 3) continue;
        if (tipo == 'NORMAL' && est != 1) continue;
        pool.add(_mapSuministroToInmueble(s));
      }
    }

    if (tipo == 'TODOS' || tipo == 'SIN_SUMINISTRO') {
      pool.addAll(_baldios);
    }

    final List<Inmueble> base = pool.where((item) {
      if (uvLow.isNotEmpty && !item.uv.toLowerCase().contains(uvLow)) return false;
      if (mzaLow.isNotEmpty && !item.mza.toLowerCase().contains(mzaLow)) return false;
      if (loteLow.isNotEmpty && !item.lote.toLowerCase().contains(loteLow)) return false;
      return true;
    }).toList();

    if (tTrim.isEmpty) {
      return base;
    }

    if (exactCodFijo != null) {
      final exact = base.where((i) => i.codFijo == exactCodFijo).toList();
      if (exact.isNotEmpty) return exact;
    }

    return base.where((item) {
      final codStr = item.codFijo?.toString() ?? '';
      return codStr.contains(tLow) ||
          item.nombre.toLowerCase().contains(tLow) ||
          item.uv.toLowerCase().contains(tLow) ||
          item.mza.toLowerCase().contains(tLow) ||
          item.lote.toLowerCase().contains(tLow);
    }).toList();
  }

  static Future<bool> cambiarEstadoSuministro({
    required int codFijo,
    required int nuevoEstado,
    String? motivo,
    String? usuario,
  }) async {
    await ensureLoaded();
    for (final s in _suministros) {
      if ((s['codFijo'] as num?)?.toInt() == codFijo) {
        final anterior = s['estadoDesc']?.toString() ?? 'Normal';
        final desc = _descEstado(nuevoEstado);
        final now = DateTime.now();
        s['estado'] = nuevoEstado;
        s['estadoDesc'] = desc;
        s['fechaCambioEstado'] = now.toIso8601String().substring(0, 10);

        _bitacora.insert(0, {
          'timestamp':
              '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}',
          'tipo': 'CAMBIO_ESTADO',
          'mensaje':
              'Cód. $codFijo: $anterior -> $desc por ${usuario ?? "app"} (${motivo ?? "Modo autónomo"})',
        });
        return true;
      }
    }
    return false;
  }

  static Map<String, dynamic>? _resolveRouteEntry(String usuario, String tipoActividad) {
    final exactKey = '$usuario|$tipoActividad';
    if (_rutas.containsKey(exactKey)) return _rutas[exactKey];
    for (final entry in _rutas.entries) {
      if (entry.key.toLowerCase() == exactKey.toLowerCase()) {
        return entry.value;
      }
    }
    if (tipoActividad.toLowerCase().contains('recone')) {
      return _rutas['Juan|Reconexion'] ?? _rutas.values.firstOrNull;
    }
    return _rutas['Pedro|Corte'] ?? _rutas.values.firstOrNull;
  }

  static Future<({List<OrdenTrabajo> ordenes, List<List<double>> rutaVial, double distanciaM})>
      obtenerRutaVialPendiente({
    required String usuario,
    String tipoActividad = 'Corte',
  }) async {
    await ensureLoaded();
    final routeData = _resolveRouteEntry(usuario, tipoActividad);
    if (routeData == null) {
      return (ordenes: <OrdenTrabajo>[], rutaVial: <List<double>>[], distanciaM: 0.0);
    }

    final rawPuntos = (routeData['puntos'] as List?) ?? [];
    final ordenes = rawPuntos
        .map((x) => OrdenTrabajo.fromJson(Map<String, dynamic>.from(x as Map), tipoActividad: tipoActividad))
        .where((o) => !_ordenesCompletadas.contains(o.idDetalle))
        .toList();

    final rawCoords = (routeData['coordenadasRuta'] as List?) ?? [];
    final rutaVial = <List<double>>[];
    for (final c in rawCoords) {
      if (c is List && c.length >= 2) {
        rutaVial.add([(c[0] as num).toDouble(), (c[1] as num).toDouble()]);
      }
    }

    final distM = (routeData['distanciaTotalM'] as num?)?.toDouble() ?? 0.0;
    return (ordenes: ordenes, rutaVial: rutaVial, distanciaM: distM);
  }

  static Future<List<OrdenTrabajo>> obtenerCortesPendientes({
    required String usuario,
    String tipoActividad = 'Corte',
  }) async {
    final res = await obtenerRutaVialPendiente(usuario: usuario, tipoActividad: tipoActividad);
    return res.ordenes;
  }

  static Future<(bool, String)> ejecutarOrden({
    required int idDetalle,
    required int codFijo,
    required String estadoOrden,
    int? lecturaMedidor,
    String? observacion,
    required double latitudGPS,
    required double longitudGPS,
    double? precisionGPS,
    List<String>? fotosBase64,
    String? usuario,
  }) async {
    await ensureLoaded();
    if (idDetalle > 0) {
      _ordenesCompletadas.add(idDetalle);
    }

    if (codFijo > 0) {
      final low = estadoOrden.toLowerCase();
      if (low.contains('cortado')) {
        await cambiarEstadoSuministro(
          codFijo: codFijo,
          nuevoEstado: 3,
          motivo: observacion ?? 'Corte ejecutado en campo (Modo Autónomo)',
          usuario: usuario,
        );
      } else if (low.contains('reconect')) {
        await cambiarEstadoSuministro(
          codFijo: codFijo,
          nuevoEstado: 1,
          motivo: observacion ?? 'Reconexión ejecutada en campo (Modo Autónomo)',
          usuario: usuario,
        );
      }
    }

    final now = DateTime.now();
    _bitacora.insert(0, {
      'timestamp':
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}',
      'tipo': 'ORDEN_CAMPO',
      'mensaje':
          'Orden #$idDetalle (Cód. $codFijo) -> $estadoOrden | Lectura: ${lecturaMedidor ?? "-"} | GPS: ${latitudGPS.toStringAsFixed(5)},${longitudGPS.toStringAsFixed(5)} | Fotos: ${fotosBase64?.length ?? 0}',
    });

    return (true, 'Orden #$idDetalle registrada localmente en modo autónomo.');
  }

  static Future<http.Response> getAdminResponse(String path) async {
    await ensureLoaded();
    dynamic payload;
    if (path.contains('/usuarios')) {
      payload = _usuarios;
    } else if (path.contains('/roles')) {
      payload = _roles;
    } else if (path.contains('/bitacora')) {
      payload = _bitacora;
    } else {
      payload = [];
    }
    final bytes = utf8.encode(jsonEncode(payload));
    return http.Response.bytes(
      bytes,
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}
