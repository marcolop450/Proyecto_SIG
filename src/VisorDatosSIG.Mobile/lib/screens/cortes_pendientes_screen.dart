import 'dart:async';
import 'package:flutter/material.dart';
import '../models/orden_trabajo.dart';
import '../services/api_service.dart';
import 'ejecucion_orden_screen.dart';
import 'login_screen.dart';

class CortesPendientesScreen extends StatefulWidget {
  const CortesPendientesScreen({super.key});

  @override
  State<CortesPendientesScreen> createState() => _CortesPendientesScreenState();
}

class _CortesPendientesScreenState extends State<CortesPendientesScreen> {
  List<OrdenTrabajo> _ordenes = [];
  bool _loading = true;
  bool _monitoreoActivo = false;
  Timer? _gpsTimer;
  int _gpsEnviadosCount = 0;

  @override
  void initState() {
    super.initState();
    _cargarOrdenes();
  }

  @override
  void dispose() {
    _gpsTimer?.cancel();
    super.dispose();
  }

  Future<void> _cargarOrdenes() async {
    setState(() => _loading = true);
    final lista = await ApiService.obtenerCortesPendientes();
    if (!mounted) return;
    setState(() {
      _ordenes = lista;
      _loading = false;
    });
  }

  void _toggleRecorrido() {
    setState(() {
      _monitoreoActivo = !_monitoreoActivo;
    });

    if (_monitoreoActivo) {
      _gpsTimer = Timer.periodic(const Duration(seconds: 12), (timer) {
        _enviarPingGPS();
      });
      _enviarPingGPS(); // Enviar de inmediato el primer ping
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Recorrido iniciado. Telemetría GPS enlazada con el servidor.'),
          backgroundColor: Color(0xFF0F6856),
          duration: Duration(seconds: 3),
        ),
      );
    } else {
      _gpsTimer?.cancel();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Recorrido y telemetría GPS detenidos.'),
          backgroundColor: Color(0xFF475569),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _enviarPingGPS() {
    _gpsEnviadosCount++;
    final user = ApiService.currentUserSession?.login ?? 'Pedro';
    // Variación realista de coordenadas para simular avance en la calle
    double lat = -16.379710 + (_gpsEnviadosCount * 0.00018);
    double lon = -60.960922 - (_gpsEnviadosCount * 0.00021);
    ApiService.enviarTelemetriaGps(
      usuario: user,
      lat: lat,
      lon: lon,
      velocidad: 18.5,
      rumbo: 45.0,
      precision: 4.0,
      estado: '$_gpsEnviadosCount/${_ordenes.length} · En recorrido hacia corte',
    );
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

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F6856),
        foregroundColor: Colors.white,
        elevation: 1,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cortes pendientes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.3,
              ),
            ),
            Text(
              tecnicoNombre,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withValues(alpha: 0.85),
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
              icon: const Icon(Icons.logout, size: 16, color: Colors.white),
              label: const Text(
                'CERRAR SESIÓN',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  letterSpacing: 0.5,
                ),
              ),
              style: TextButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.15),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              ),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF0F6856)))
          : RefreshIndicator(
              onRefresh: _cargarOrdenes,
              color: const Color(0xFF0F6856),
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
                                '${_ordenes.length} cortes asignados',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _monitoreoActivo
                                      ? const Color(0xFFD1FAE5)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _monitoreoActivo
                                        ? const Color(0xFFA7F3D0)
                                        : const Color(0xFFE2E8F0),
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
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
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
                                    : const Color(0xFF0F6856),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                elevation: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    child: Text(
                      'SECUENCIA ÓPTIMA DE VISITAS (DIJKSTRA)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Lista de Tarjetas de Trabajo
                  ..._ordenes.map((item) => _buildTarjetaOrden(item)),
                ],
              ),
            ),
    );
  }

  Widget _buildTarjetaOrden(OrdenTrabajo item) {
    bool ejecutada = item.estadoOrden == 'Cortado' || item.estadoOrden == 'Observado';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: ejecutada ? const Color(0xFFCBD5E1) : const Color(0xFFE2E8F0),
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
              // Círculo Verde Numerado a la Izquierda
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

              // Datos del Socio / Abonado
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nombreTitular,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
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
                            color: Color(0xFF0F6856),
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
                        color: Color(0xFF64748B),
                        fontFamily: 'monospace',
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.estadoRuta,
                      style: const TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: Color(0xFF94A3B8),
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
