import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/asignacion_resumen.dart';
import '../models/orden_trabajo.dart';
import '../services/api_service.dart';
import 'ejecucion_orden_screen.dart';
import 'login_screen.dart';

class CortesPendientesScreen extends StatefulWidget {
  final String? lockedTipoActividad;

  const CortesPendientesScreen({super.key, this.lockedTipoActividad});

  @override
  State<CortesPendientesScreen> createState() => _CortesPendientesScreenState();
}

class _CortesPendientesScreenState extends State<CortesPendientesScreen> {
  List<AsignacionResumen> _asignaciones = [];
  AsignacionResumen? _asignacionActiva;
  List<OrdenTrabajo> _ordenes = [];
  List<List<double>> _rutaVialSim = [];
  late String _tipoActividad;
  bool _loading = true;
  bool _actionBusy = false;
  String? _errorMensaje;
  bool _monitoreoActivo = false;
  Timer? _gpsTimer;
  int _gpsEnviadosCount = 0;
  int _simVertexIdx = 0;

  @override
  void initState() {
    super.initState();
    _tipoActividad = widget.lockedTipoActividad ?? ApiService.selectedTipoActividad;
    ApiService.selectedTipoActividad = _tipoActividad;
    _cargarAsignaciones();
  }

  @override
  void dispose() {
    _gpsTimer?.cancel();
    super.dispose();
  }

  Future<void> _cargarAsignaciones({int? keepSelectedId}) async {
    setState(() {
      _loading = true;
      _errorMensaje = null;
    });
    try {
      final user = ApiService.currentUserSession?.login;
      final isPlanificador = ApiService.isAdmin || ApiService.isOperador;
      final lista = await ApiService.listarAsignaciones(
        usuario: isPlanificador ? 'Todos' : (user ?? 'Pedro'),
        tipoActividad: _tipoActividad,
      );

      AsignacionResumen? sel;
      final targetId = keepSelectedId ?? _asignacionActiva?.idAsignacion;
      if (targetId != null) {
        for (final a in lista) {
          if (a.idAsignacion == targetId) {
            sel = a;
            break;
          }
        }
      }
      if (sel == null && lista.isNotEmpty) {
        sel = lista.first;
      }

      List<OrdenTrabajo> puntos = [];
      List<List<double>> ruta = [];
      if (sel != null) {
        final det = await ApiService.obtenerDetalleAsignacion(
          sel.idAsignacion,
          usuario: sel.usuarioTecnico,
          tipoActividad: sel.tipoActividad,
        );
        if (det != null) {
          sel = det.asignacion;
          puntos = det.puntos;
          ruta = det.coordenadasRuta;
        }
      }

      if (!mounted) return;
      ApiService.selectedTipoActividad = _tipoActividad;
      ApiService.selectedAsignacionId = sel?.idAsignacion;
      setState(() {
        _asignaciones = lista;
        _asignacionActiva = sel;
        _ordenes = puntos;
        _rutaVialSim = ruta;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _asignaciones = [];
        _asignacionActiva = null;
        _ordenes = [];
        _loading = false;
        _errorMensaje = 'No se pudo conectar con el servidor para consultar las asignaciones.';
      });
    }
  }

  Future<void> _seleccionarAsignacion(AsignacionResumen asig) async {
    ApiService.selectedAsignacionId = asig.idAsignacion;
    await _cargarAsignaciones(keepSelectedId: asig.idAsignacion);
    ApiService.dataVersion.value++;
  }

  Future<void> _seguirAsignacion() async {
    final active = _asignacionActiva;
    if (active == null) return;
    setState(() => _actionBusy = true);
    final (ok, msg) = await ApiService.iniciarAsignacion(active.idAsignacion);
    if (!mounted) return;
    setState(() => _actionBusy = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: const Color(0xFF2E4636)),
      );
      await _cargarAsignaciones(keepSelectedId: active.idAsignacion);
      if (!_monitoreoActivo) {
        await _toggleRecorrido();
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: const Color(0xFFB84A39)),
      );
    }
  }

  Future<void> _completarAsignacion() async {
    final active = _asignacionActiva;
    if (active == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Completar Asignación #${active.idAsignacion}'),
        content: Text(
          active.pendientes > 0
              ? 'Quedan ${active.pendientes} puntos pendientes en esta asignación. ¿Desea finalizarla y sincronizar el estado con la Web?'
              : '¿Desea marcar la Asignación #${active.idAsignacion} como Finalizada?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E4636),
              foregroundColor: Colors.white,
            ),
            child: const Text('Completar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _actionBusy = true);
    final (ok, msg) = await ApiService.completarAsignacion(
      active.idAsignacion,
      tipoActividad: active.tipoActividad,
    );
    if (!mounted) return;
    setState(() => _actionBusy = false);

    if (_monitoreoActivo) {
      _gpsTimer?.cancel();
      setState(() => _monitoreoActivo = false);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: ok ? const Color(0xFF2E4636) : const Color(0xFFB84A39),
      ),
    );
    await _cargarAsignaciones(keepSelectedId: active.idAsignacion);
  }

  Future<bool> _asegurarPermisoGps() async {
    final servicioActivo = await Geolocator.isLocationServiceEnabled();
    if (!servicioActivo) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Active el GPS del dispositivo para iniciar el monitoreo.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Permiso de ubicación GPS requerido para emitir telemetría.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
    return true;
  }

  Future<void> _toggleRecorrido() async {
    if (!_monitoreoActivo) {
      if (ApiService.modoSimulacion) {
        if (_rutaVialSim.isEmpty) {
          _rutaVialSim = _ordenes.map((o) => [o.destinoLat, o.destinoLon]).toList();
        }
        _simVertexIdx = 0;
        setState(() => _monitoreoActivo = true);
        _gpsTimer = Timer.periodic(const Duration(seconds: 4), (_) {
          _enviarPingGPS();
        });
        await _enviarPingGPS();
        return;
      }

      final tienePermiso = await _asegurarPermisoGps();
      if (!tienePermiso || !mounted) return;

      setState(() => _monitoreoActivo = true);
      _gpsTimer = Timer.periodic(const Duration(seconds: 120), (_) {
        _enviarPingGPS();
      });
      await _enviarPingGPS();
    } else {
      _gpsTimer?.cancel();
      setState(() => _monitoreoActivo = false);
    }
  }

  Future<void> _enviarPingGPS() async {
    try {
      final user = ApiService.currentUserSession?.login ?? 'Pedro';
      if (ApiService.modoSimulacion) {
        double lat = -16.378061;
        double lon = -60.965210;
        bool terminado = false;
        if (_rutaVialSim.isNotEmpty) {
          if (_simVertexIdx >= _rutaVialSim.length) {
            terminado = true;
          } else {
            final pt = _rutaVialSim[_simVertexIdx];
            lat = pt[0];
            lon = pt[1];
            _simVertexIdx++;
            if (_simVertexIdx >= _rutaVialSim.length) terminado = true;
          }
        }
        _gpsEnviadosCount++;
        await ApiService.enviarTelemetriaGps(
          usuario: user,
          lat: lat,
          lon: lon,
          velocidad: 20.0,
          rumbo: 0.0,
          precision: 4.0,
          estado: terminado
              ? 'Recorrido completado ($_gpsEnviadosCount pings)'
              : 'Asig #${_asignacionActiva?.idAsignacion ?? 0} · En ruta ($_tipoActividad)',
          idAsignacion: _asignacionActiva?.idAsignacion,
        );
        if (terminado) {
          _gpsTimer?.cancel();
          if (mounted) setState(() => _monitoreoActivo = false);
        } else if (mounted) {
          setState(() {});
        }
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      _gpsEnviadosCount++;
      await ApiService.enviarTelemetriaGps(
        usuario: user,
        lat: pos.latitude,
        lon: pos.longitude,
        velocidad: pos.speed >= 0 ? (pos.speed * 3.6) : 0.0,
        rumbo: pos.heading >= 0 ? pos.heading : 0.0,
        precision: pos.accuracy,
        estado: 'Asig #${_asignacionActiva?.idAsignacion ?? 0} · En recorrido ($_tipoActividad)',
        idAsignacion: _asignacionActiva?.idAsignacion,
      );
    } catch (_) {}
  }

  void _cerrarSesion() {
    _gpsTimer?.cancel();
    ApiService.logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  Color _estadoColor(String est) {
    if (est == 'Finalizado') return const Color(0xFF15803D);
    if (est == 'En Curso') return const Color(0xFFB45309);
    return const Color(0xFF4F524C);
  }

  @override
  Widget build(BuildContext context) {
    final tecnicoNombre = ApiService.currentUserSession?.nombre ?? 'Pedro';
    final esReconexion = _tipoActividad == 'Reconexion';
    final active = _asignacionActiva;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF2C2D2A),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              esReconexion ? 'Asignaciones de Reconexión' : 'Asignaciones de Corte',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
            ),
            Text(
              '$tecnicoNombre · ${ApiService.isOfflineMode ? "Modo Local" : "Servidor Compartido"}',
              style: const TextStyle(fontSize: 11, color: Color(0xFF4F524C)),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => _cargarAsignaciones(keepSelectedId: active?.idAsignacion),
            icon: const Icon(Icons.refresh, size: 20),
            tooltip: 'Sincronizar asignaciones',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: TextButton.icon(
              onPressed: _cerrarSesion,
              icon: const Icon(Icons.logout, size: 15, color: Color(0xFFDC2626)),
              label: const Text(
                'SALIR',
                style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold, fontSize: 11),
              ),
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFFFEF2F2),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (widget.lockedTipoActividad == null)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Cortes')),
                      selected: _tipoActividad == 'Corte',
                      selectedColor: const Color(0xFF2E4636),
                      labelStyle: TextStyle(
                        color: _tipoActividad == 'Corte' ? Colors.white : const Color(0xFF24382B),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      onSelected: (_) {
                        if (_tipoActividad != 'Corte') {
                          setState(() {
                            _tipoActividad = 'Corte';
                            _asignacionActiva = null;
                          });
                          ApiService.selectedTipoActividad = 'Corte';
                          ApiService.selectedAsignacionId = null;
                          _cargarAsignaciones();
                          ApiService.dataVersion.value++;
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Reconexiones')),
                      selected: _tipoActividad == 'Reconexion',
                      selectedColor: const Color(0xFF2E4636),
                      labelStyle: TextStyle(
                        color: _tipoActividad == 'Reconexion' ? Colors.white : const Color(0xFF24382B),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      onSelected: (_) {
                        if (_tipoActividad != 'Reconexion') {
                          setState(() {
                            _tipoActividad = 'Reconexion';
                            _asignacionActiva = null;
                          });
                          ApiService.selectedTipoActividad = 'Reconexion';
                          ApiService.selectedAsignacionId = null;
                          _cargarAsignaciones();
                          ApiService.dataVersion.value++;
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E4636)))
                : RefreshIndicator(
                    onRefresh: () => _cargarAsignaciones(keepSelectedId: active?.idAsignacion),
                    color: const Color(0xFF2E4636),
                    child: ListView(
                      padding: const EdgeInsets.all(14),
                      children: [
                        if (_errorMensaje != null)
                          Card(
                            color: const Color(0xFFFEF2F2),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(_errorMensaje!, style: const TextStyle(color: Color(0xFF991B1B))),
                            ),
                          ),
                        // Selector horizontal de todas las asignaciones disponibles
                        if (_asignaciones.isNotEmpty) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'MIS ASIGNACIONES (${_asignaciones.length})',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF575A53),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              Text(
                                'Toque una asignación para seguir',
                                style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 108,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _asignaciones.length,
                              separatorBuilder: (_, _) => const SizedBox(width: 10),
                              itemBuilder: (ctx, idx) {
                                final a = _asignaciones[idx];
                                final sel = active?.idAsignacion == a.idAsignacion;
                                final pct = a.totalPuntos > 0 ? a.completados / a.totalPuntos : 0.0;
                                return InkWell(
                                  onTap: () => _seleccionarAsignacion(a),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    width: 215,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: sel ? const Color(0xFFFAF9F5) : Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: sel ? const Color(0xFF2E4636) : const Color(0xFFDCD8CC),
                                        width: sel ? 2 : 1,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              'Asignación #${a.idAsignacion}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                                color: Color(0xFF2E4636),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: _estadoColor(a.estado).withValues(alpha: 0.14),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                a.estado,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: _estadoColor(a.estado),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          '${a.usuarioTecnico} · ${a.completados}/${a.totalPuntos} completados',
                                          style: const TextStyle(fontSize: 11, color: Color(0xFF4F524C)),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(4),
                                          child: LinearProgressIndicator(
                                            value: pct,
                                            minHeight: 6,
                                            backgroundColor: const Color(0xFFE8EFEA),
                                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2E4636)),
                                          ),
                                        ),
                                        Text(
                                          '${a.pendientes} pendientes · ${a.distanciaTotalM.round()} m',
                                          style: const TextStyle(fontSize: 10, color: Color(0xFF6B6E67)),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        if (active != null) ...[
                          // Panel de acción de la asignación seleccionada (Seguir / Completar / Telemetría)
                          Card(
                            elevation: 1,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: const BorderSide(color: Color(0xFFDCD8CC)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Asignación #${active.idAsignacion} (${active.estado})',
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF24382B),
                                        ),
                                      ),
                                      Text(
                                        '${active.completados}/${active.totalPuntos}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF2E4636),
                                          fontFamily: 'monospace',
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  SwitchListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    title: const Text(
                                      'Modo Simulación GPS / Cámara',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF24382B)),
                                    ),
                                    subtitle: Text(
                                      ApiService.modoSimulacion
                                          ? 'Simula GPS en San Ignacio ($_gpsEnviadosCount pings)'
                                          : 'Usa GPS satelital real del teléfono',
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF575A53)),
                                    ),
                                    value: ApiService.modoSimulacion,
                                    activeThumbColor: const Color(0xFF2E4636),
                                    onChanged: (val) => setState(() => ApiService.modoSimulacion = val),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      if (active.estado != 'Finalizado')
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: _actionBusy
                                                ? null
                                                : (active.estado == 'Pendiente' ? _seguirAsignacion : _toggleRecorrido),
                                            icon: Icon(
                                              _monitoreoActivo ? Icons.stop_circle : Icons.navigation,
                                              size: 16,
                                            ),
                                            label: Text(
                                              _monitoreoActivo
                                                  ? 'DETENER GPS'
                                                  : (active.estado == 'Pendiente' ? 'SEGUIR ASIGNACIÓN' : 'INICIAR GPS'),
                                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: _monitoreoActivo
                                                  ? const Color(0xFFB84A39)
                                                  : const Color(0xFF2E4636),
                                              foregroundColor: Colors.white,
                                              padding: const EdgeInsets.symmetric(vertical: 11),
                                              elevation: 0,
                                            ),
                                          ),
                                        ),
                                      if (active.estado != 'Finalizado') const SizedBox(width: 8),
                                      if (active.estado != 'Finalizado')
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: _actionBusy ? null : _completarAsignacion,
                                            icon: const Icon(Icons.done_all, size: 16),
                                            label: const Text(
                                              'COMPLETAR',
                                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: const Color(0xFF2E4636),
                                              side: const BorderSide(color: Color(0xFF2E4636), width: 1.4),
                                              padding: const EdgeInsets.symmetric(vertical: 11),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Text(
                              'PUNTOS DE LA ASIGNACIÓN (DIJKSTRA)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF575A53),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ..._ordenes.map((item) => _buildTarjetaOrden(item, active.idAsignacion)),
                        ] else ...[
                          Card(
                            color: Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
                              child: Column(
                                children: [
                                  const Icon(Icons.check_circle_outline, size: 42, color: Color(0xFF2E4636)),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No existen asignaciones de $_tipoActividad para $tecnicoNombre.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF4F524C)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTarjetaOrden(OrdenTrabajo item, int idAsignacion) {
    final ejecutada = item.estadoOrden == 'Cortado' ||
        item.estadoOrden == 'Reconectado' ||
        item.estadoOrden == 'Observado';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: Color(0xFFE2DFD6)),
      ),
      child: InkWell(
        onTap: () async {
          final res = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EjecucionOrdenScreen(orden: item),
            ),
          );
          if (res == true) {
            _cargarAsignaciones(keepSelectedId: idAsignacion);
          }
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: ejecutada ? const Color(0xFF94A3B8) : const Color(0xFF2E4636),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${item.ordenSecuencia}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nombreTitular,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF24382B)),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          'Código fijo: ${item.codFijo}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2E4636),
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: ejecutada ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.estadoOrden.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: ejecutada ? const Color(0xFF166534) : const Color(0xFF92400E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lat. ${item.destinoLat.toStringAsFixed(6)} · Lon. ${item.destinoLon.toStringAsFixed(6)}',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF575A53), fontFamily: 'monospace'),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFF94A3B8), size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
