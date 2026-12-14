import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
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
  List<OrdenTrabajo> _ordenes = [];
  late String _tipoActividad; // 'Corte' o 'Reconexion'
  bool _loading = true;
  String? _errorMensaje;
  bool _monitoreoActivo = false;
  Timer? _gpsTimer;
  int _gpsEnviadosCount = 0;
  List<List<double>> _rutaVialSim = [];
  int _simVertexIdx = 0;

  @override
  void initState() {
    super.initState();
    _tipoActividad = widget.lockedTipoActividad ?? 'Corte';
    _cargarOrdenes();
  }

  @override
  void dispose() {
    _gpsTimer?.cancel();
    super.dispose();
  }

  Future<void> _cargarOrdenes() async {
    setState(() {
      _loading = true;
      _errorMensaje = null;
    });
    try {
      final lista = await ApiService.obtenerCortesPendientes(
        tipoActividad: _tipoActividad,
      );
      if (!mounted) return;
      setState(() {
        _ordenes = lista;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _ordenes = [];
        _loading = false;
        _errorMensaje = 'No se pudo conectar con el servidor para consultar las órdenes.';
      });
    }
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
        try {
          final ruta = await ApiService.obtenerRutaVialPendiente(tipoActividad: _tipoActividad);
          _rutaVialSim = ruta.rutaVial;
        } catch (_) {
          _rutaVialSim = _ordenes.map((o) => [o.destinoLat, o.destinoLon]).toList();
        }
        _simVertexIdx = 0;
        setState(() => _monitoreoActivo = true);
        _gpsTimer = Timer.periodic(const Duration(seconds: 4), (_) {
          _enviarPingGPS();
        });
        await _enviarPingGPS();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Simulación iniciada. Enviando posición GPS por calles cada 4 s.'),
            backgroundColor: Color(0xFF2E4636),
            duration: Duration(seconds: 3),
          ),
        );
        return;
      }

      final tienePermiso = await _asegurarPermisoGps();
      if (!tienePermiso || !mounted) return;

      setState(() => _monitoreoActivo = true);
      _gpsTimer = Timer.periodic(const Duration(seconds: 120), (_) {
        _enviarPingGPS();
      });
      await _enviarPingGPS();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Recorrido iniciado. Telemetría GPS real cada 120 s.'),
          backgroundColor: Color(0xFF2E4636),
          duration: Duration(seconds: 3),
        ),
      );
    } else {
      _gpsTimer?.cancel();
      setState(() => _monitoreoActivo = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Recorrido y telemetría GPS detenidos.'),
          backgroundColor: Color(0xFF4F524C),
          duration: Duration(seconds: 2),
        ),
      );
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
            if (_simVertexIdx >= _rutaVialSim.length) {
              terminado = true;
            }
          }
        } else if (_ordenes.isNotEmpty) {
          if (_simVertexIdx >= _ordenes.length) {
            terminado = true;
          } else {
            final ord = _ordenes[_simVertexIdx];
            lat = ord.destinoLat;
            lon = ord.destinoLon;
            _simVertexIdx++;
            if (_simVertexIdx >= _ordenes.length) {
              terminado = true;
            }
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
              ? 'Recorrido completado ($_gpsEnviadosCount pings · $_tipoActividad)'
              : '$_gpsEnviadosCount/${_ordenes.length} · Simulado en calle ($_tipoActividad)',
        );
        if (terminado) {
          _gpsTimer?.cancel();
          _gpsTimer = null;
          if (mounted) {
            setState(() => _monitoreoActivo = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Recorrido simulado completado (llegó al último punto).'),
                backgroundColor: Color(0xFF2E4636),
              ),
            );
          }
          return;
        }
        if (mounted) setState(() {});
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
        estado: '$_gpsEnviadosCount/${_ordenes.length} · En recorrido ($_tipoActividad)',
      );
    } catch (_) {
      // Ignorar fallo puntual de lectura satelital para reintentar en el siguiente ciclo
    }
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

  @override
  Widget build(BuildContext context) {
    final tecnicoNombre = ApiService.currentUserSession?.nombre ?? 'Pedro';
    final esReconexion = _tipoActividad == 'Reconexion';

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
              esReconexion ? 'Reconexiones pendientes' : 'Cortes pendientes',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2C2D2A),
                letterSpacing: -0.3,
              ),
            ),
            Text(
              tecnicoNombre,
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF4F524C),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: TextButton.icon(
              onPressed: _cerrarSesion,
              icon: const Icon(Icons.logout, size: 16, color: Color(0xFFDC2626)),
              label: const Text(
                'SALIR',
                style: TextStyle(
                  color: Color(0xFFDC2626),
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  letterSpacing: 0.5,
                ),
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
          if (widget.lockedTipoActividad == null) ...[
            // Selector de Bandeja: Corte vs Reconexion (solo Admin/Operador)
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
                          setState(() => _tipoActividad = 'Corte');
                          _cargarOrdenes();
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
                          setState(() => _tipoActividad = 'Reconexion');
                          _cargarOrdenes();
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF2E4636)))
                : RefreshIndicator(
                    onRefresh: _cargarOrdenes,
                    color: const Color(0xFF2E4636),
                    child: ListView(
                      padding: const EdgeInsets.all(14),
                      children: [
                        // Tarjeta de Control de Recorrido (Tracking GPS)
                        Card(
                          elevation: 1.5,
                          color: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      esReconexion
                                          ? '${_ordenes.length} reconexiones asignadas'
                                          : '${_ordenes.length} cortes asignados',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF24382B),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: _monitoreoActivo
                                            ? const Color(0xFFD1FAE5)
                                            : const Color(0xFFFAF9F5),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: _monitoreoActivo
                                              ? const Color(0xFFA7F3D0)
                                              : const Color(0xFFE2DFD6),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: _monitoreoActivo
                                                  ? const Color(0xFF10B981)
                                                  : const Color(0xFF94A3B8),
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            _monitoreoActivo
                                                ? 'En recorrido activo'
                                                : 'Monitoreo detenido',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: _monitoreoActivo
                                                  ? const Color(0xFF065F46)
                                                  : const Color(0xFF575A53),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  title: const Text(
                                    'Modo Simulación (Demo presentación)',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF24382B)),
                                  ),
                                  subtitle: Text(
                                    ApiService.modoSimulacion
                                        ? 'Simula GPS en San Ignacio y cámara sin bloqueo físico ($_gpsEnviadosCount pings)'
                                        : 'Usa sensor GPS y cámara física del dispositivo',
                                    style: const TextStyle(fontSize: 11, color: Color(0xFF575A53)),
                                  ),
                                  value: ApiService.modoSimulacion,
                                  activeThumbColor: const Color(0xFF2E4636),
                                  onChanged: (val) {
                                    setState(() => ApiService.modoSimulacion = val);
                                  },
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: _toggleRecorrido,
                                    icon: Icon(
                                      _monitoreoActivo ? Icons.stop_circle : Icons.navigation,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _monitoreoActivo
                                          ? 'DETENER RECORRIDO'
                                          : 'INICIAR RECORRIDO',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _monitoreoActivo
                                          ? const Color(0xFFDC2626)
                                          : const Color(0xFF2E4636),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      elevation: 0,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_errorMensaje != null)
                          Card(
                            color: const Color(0xFFFEF2F2),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                _errorMensaje!,
                                style: const TextStyle(color: Color(0xFF991B1B), fontSize: 13),
                              ),
                            ),
                          )
                        else if (_ordenes.isEmpty)
                          Card(
                            color: Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
                              child: Column(
                                children: [
                                  const Icon(Icons.check_circle_outline, size: 42, color: Color(0xFF2E4636)),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No existen órdenes pendientes de $_tipoActividad para $tecnicoNombre.',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF4F524C),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else ...[
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            child: Text(
                              'SECUENCIA ÓPTIMA DE VISITAS (DIJKSTRA)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF575A53),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          ..._ordenes.map((item) => _buildTarjetaOrden(item)),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTarjetaOrden(OrdenTrabajo item) {
    bool ejecutada = item.estadoOrden == 'Cortado' ||
        item.estadoOrden == 'Reconectado' ||
        item.estadoOrden == 'Observado';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: ejecutada ? const Color(0xFFDFDBD1) : const Color(0xFFE2DFD6),
        ),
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
            _cargarOrdenes();
          }
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: ejecutada ? const Color(0xFF94A3B8) : const Color(0xFF10B981),
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    '${item.ordenSecuencia}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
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
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF24382B),
                      ),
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
                        if (ejecutada) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: item.estadoOrden == 'Cortado'
                                  ? const Color(0xFFFEE2E2)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              item.estadoOrden.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: item.estadoOrden == 'Cortado'
                                    ? const Color(0xFF991B1B)
                                    : const Color(0xFF92400E),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lat. ${item.destinoLat.toStringAsFixed(6)} · Lon. ${item.destinoLon.toStringAsFixed(6)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF575A53),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Color(0xFF94A3B8),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
