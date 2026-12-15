import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/inmueble.dart';
import '../models/orden_trabajo.dart';
import '../services/api_service.dart';
import '../widgets/map_3d_embed.dart';
import 'ejecucion_orden_screen.dart';

class MapScreen extends StatefulWidget {
  final LatLng? targetLocation;
  final Inmueble? selectedInmueble;

  const MapScreen({super.key, this.targetLocation, this.selectedInmueble});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  List<Inmueble> _inmuebles = [];
  List<OrdenTrabajo> _miRuta = [];
  List<LatLng> _rutaVialCoords = [];
  List<double> _cumDistM = [];
  double _totalDistM = 0;
  bool _loading = false;
  LatLng _center = const LatLng(-16.377, -60.963);
  int _estadoSeleccionado = 0; // 0=Todos, 1=Normal, 2=Para Corte, 3=Cortado, 4=Mi Ruta

  Timer? _simTimer;
  bool _simPlaying = false;
  double _simDistM = 0;
  double _simSpeedMult = 1.0;
  int _gpsSyncTicks = 0;

  // Estilo de capa base (OSM confiable, OpenTopoMap, Carto Voyager, Esri Satélite, Lienzo Blanco)
  String _capaBase = 'osm';
  bool _modo3D = false;
  LatLngBounds? _visibleBounds;
  bool _mostrarPuntosSuministro = true;
  bool _soloSeleccionado = false;
  Inmueble? _selectedItem;

  @override
  void initState() {
    super.initState();
    _selectedItem = widget.selectedInmueble;
    if (widget.targetLocation != null) {
      _center = widget.targetLocation!;
      _soloSeleccionado = true; // Por defecto aislar el predio buscado para no confundirlo
    }
    ApiService.dataVersion.addListener(_onExternalDataChanged);
    _cargarPuntos();
  }

  void _onExternalDataChanged() {
    if (mounted) _cargarPuntos();
  }

  @override
  void dispose() {
    ApiService.dataVersion.removeListener(_onExternalDataChanged);
    _simTimer?.cancel();
    super.dispose();
  }

  double _haversineM(LatLng a, LatLng b) {
    const r = 6371000.0;
    final dLat = (b.latitude - a.latitude) * math.pi / 180.0;
    final dLon = (b.longitude - a.longitude) * math.pi / 180.0;
    final s1 = math.sin(dLat / 2);
    final s2 = math.sin(dLon / 2);
    final x = s1 * s1 +
        math.cos(a.latitude * math.pi / 180.0) *
            math.cos(b.latitude * math.pi / 180.0) *
            s2 *
            s2;
    return 2.0 * r * math.atan2(math.sqrt(x), math.sqrt(1.0 - x));
  }

  void _recalcularDistancias(List<LatLng> pts) {
    _cumDistM = [0.0];
    double acc = 0.0;
    for (int i = 1; i < pts.length; i++) {
      acc += _haversineM(pts[i - 1], pts[i]);
      _cumDistM.add(acc);
    }
    _totalDistM = acc;
  }

  void _encuadrarRuta() {
    final pts = _rutaVialCoords.isNotEmpty
        ? _rutaVialCoords
        : _miRuta.map((o) => LatLng(o.destinoLat, o.destinoLon)).toList();
    if (pts.isEmpty) return;
    if (pts.length == 1) {
      _mapController.move(pts.first, 17.0);
    } else {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: LatLngBounds.fromPoints(pts),
          padding: const EdgeInsets.fromLTRB(36, 70, 36, 95),
        ),
      );
    }
  }

  void _pausarSimulacion() {
    _simTimer?.cancel();
    _simTimer = null;
    if (_simPlaying && mounted) {
      setState(() => _simPlaying = false);
    }
  }

  void _toggleSimulacion() {
    if (_rutaVialCoords.length < 2 || _totalDistM <= 0) return;
    if (_simPlaying) {
      _pausarSimulacion();
      return;
    }

    if (_simDistM >= _totalDistM) {
      _simDistM = 0;
    }

    final baseSpeedMps = math.max(18.0, _totalDistM / 25.0);
    setState(() => _simPlaying = true);
    _gpsSyncTicks = 48; // Enviar primer ping casi inmediato

    _simTimer?.cancel();
    _simTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted) {
        _simTimer?.cancel();
        return;
      }
      final stepM = baseSpeedMps * _simSpeedMult * 0.05;
      final nextDist = _simDistM + stepM;
      if (nextDist >= _totalDistM) {
        setState(() {
          _simDistM = _totalDistM;
          _simPlaying = false;
        });
        _simTimer?.cancel();
        _simTimer = null;
        _enviarGpsSimulado(1.0);
      } else {
        setState(() {
          _simDistM = nextDist;
        });
        _gpsSyncTicks++;
        if (_gpsSyncTicks >= 50) {
          _gpsSyncTicks = 0;
          _enviarGpsSimulado(_simDistM / _totalDistM);
        }
      }
    });
  }

  void _reiniciarSimulacion() {
    _pausarSimulacion();
    setState(() => _simDistM = 0);
  }

  void _ciclarVelocidad() {
    setState(() {
      if (_simSpeedMult < 1.5) {
        _simSpeedMult = 2.0;
      } else if (_simSpeedMult < 3.0) {
        _simSpeedMult = 4.0;
      } else {
        _simSpeedMult = 1.0;
      }
    });
  }

  ({LatLng pos, List<LatLng> trail}) _estadoSimulacionActual() {
    if (_rutaVialCoords.isEmpty) {
      return (pos: _center, trail: const []);
    }
    if (_rutaVialCoords.length == 1 || _simDistM <= 0 || _cumDistM.length != _rutaVialCoords.length) {
      return (pos: _rutaVialCoords.first, trail: [_rutaVialCoords.first]);
    }
    if (_simDistM >= _totalDistM) {
      return (pos: _rutaVialCoords.last, trail: List<LatLng>.from(_rutaVialCoords));
    }

    final trail = <LatLng>[_rutaVialCoords.first];
    LatLng current = _rutaVialCoords.first;
    for (int i = 1; i < _rutaVialCoords.length; i++) {
      final dPrev = _cumDistM[i - 1];
      final dCur = _cumDistM[i];
      if (_simDistM >= dCur) {
        trail.add(_rutaVialCoords[i]);
        current = _rutaVialCoords[i];
      } else {
        final segLen = math.max(0.001, dCur - dPrev);
        final ratio = (_simDistM - dPrev) / segLen;
        final a = _rutaVialCoords[i - 1];
        final b = _rutaVialCoords[i];
        current = LatLng(
          a.latitude + (b.latitude - a.latitude) * ratio,
          a.longitude + (b.longitude - a.longitude) * ratio,
        );
        trail.add(current);
        break;
      }
    }
    return (pos: current, trail: trail);
  }

  void _enviarGpsSimulado(double ratio) {
    final user = ApiService.currentUserSession?.login;
    if (user == null || user.isEmpty) return;
    final state = _estadoSimulacionActual();
    final pct = (ratio.clamp(0.0, 1.0) * 100).round();
    ApiService.enviarTelemetriaGps(
      usuario: user,
      lat: state.pos.latitude,
      lon: state.pos.longitude,
      velocidad: 20.0 * _simSpeedMult,
      rumbo: 0,
      precision: 4.0,
      estado: 'Recorrido simulado ($pct%)',
      idAsignacion: ApiService.selectedAsignacionId,
    );
  }

  Future<void> _cargarPuntos() async {
    _pausarSimulacion();
    setState(() => _loading = true);
    final items = await ApiService.buscarInmuebles(tipoPredio: 'CON_SUMINISTRO');
    if (!mounted) return;

    final List<Inmueble> puntos = items.where((i) => i.latitud != null && i.longitud != null).toList();

    List<OrdenTrabajo> rutaAsignada = [];
    List<LatLng> rutaVialPts = [];
    final bool esTecnicoORuta = ApiService.isCortador ||
        ApiService.isReconectador ||
        ApiService.isOperador ||
        ApiService.isAdmin;
    if (esTecnicoORuta) {
      try {
        final tipo = (ApiService.isAdmin || ApiService.isOperador)
            ? ApiService.selectedTipoActividad
            : ((ApiService.isReconectador && !ApiService.isCortador) ? 'Reconexion' : 'Corte');
        final rutaRes = await ApiService.obtenerRutaVialPendiente(
          tipoActividad: tipo,
          idAsignacion: ApiService.selectedAsignacionId,
        );
        rutaAsignada = rutaRes.ordenes;
        rutaVialPts = rutaRes.rutaVial
            .map((c) => LatLng(c[0], c[1]))
            .toList();
      } catch (_) {}
    }

    // Asegurar que el predio seleccionado siempre esté en la lista, incluso si es baldío o no estaba en los primeros 300
    if (_selectedItem != null && _selectedItem!.latitud != null && _selectedItem!.longitud != null) {
      final exists = puntos.any((p) =>
          (p.codFijo != null && p.codFijo == _selectedItem!.codFijo) ||
          (p.idLote > 0 && p.idLote == _selectedItem!.idLote));
      if (!exists) {
        puntos.insert(0, _selectedItem!);
      }
    }

    if (!mounted) return;

    _recalcularDistancias(rutaVialPts);
    final bool autoMiRuta = widget.targetLocation == null &&
        rutaAsignada.isNotEmpty &&
        (ApiService.isCortador || ApiService.isReconectador);

    setState(() {
      _inmuebles = puntos;
      _miRuta = rutaAsignada;
      _rutaVialCoords = rutaVialPts;
      _simDistM = 0;
      if (autoMiRuta) {
        _estadoSeleccionado = 4;
      }
      _loading = false;
    });

    if (widget.targetLocation != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(widget.targetLocation!, 17.5);
      });
    } else if (_estadoSeleccionado == 4 && _miRuta.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _encuadrarRuta());
    }
  }

  String _getUrlTemplate() {
    switch (_capaBase) {
      case 'esri':
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';
      case 'topo':
        return 'https://a.tile.opentopomap.org/{z}/{x}/{y}.png';
      case 'street':
        return 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Street_Map/MapServer/tile/{z}/{y}/{x}';
      case 'osm':
      default:
        return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
    }
  }

  void _abrirSelectorCapas() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.85,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCD8CC),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Icon(Icons.layers, size: 20, color: Color(0xFF2E4636)),
                      SizedBox(width: 8),
                      Text(
                        'Capas del Mapa (Estilo Web)',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Seleccione la cartografía base para visualizar el territorio de San Ignacio de Velasco.',
                    style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                  ),
                  const Divider(height: 20),

                  const Text(
                    'Modo de Visualización',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setModalState(() => _modo3D = false);
                            setState(() => _modo3D = false);
                          },
                          icon: const Icon(Icons.map_outlined, size: 16),
                          label: const Text('Vista 2D', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: !_modo3D ? const Color(0xFF2E4636) : Colors.white,
                            foregroundColor: !_modo3D ? Colors.white : const Color(0xFF2C2D2A),
                            side: BorderSide(color: !_modo3D ? const Color(0xFF2E4636) : const Color(0xFFDCD8CC)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setModalState(() => _modo3D = true);
                            setState(() => _modo3D = true);
                          },
                          icon: const Icon(Icons.view_in_ar, size: 16),
                          label: const Text('Vista 3D', style: TextStyle(fontSize: 12)),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _modo3D ? const Color(0xFF2E4636) : Colors.white,
                            foregroundColor: _modo3D ? Colors.white : const Color(0xFF2C2D2A),
                            side: BorderSide(color: _modo3D ? const Color(0xFF2E4636) : const Color(0xFFDCD8CC)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),

                  // Opción 1: Calles Urbano (OpenStreetMap)
                  _buildCapaRadio(
                    titulo: 'Calles Urbano (OpenStreetMap)',
                    subtitulo: 'Trazado vial, nomenclatura urbana y sentidos',
                    valor: 'osm',
                    icono: Icons.map,
                    setModalState: setModalState,
                  ),

                  // Opción 2: Topográfico (OpenTopoMap)
                  _buildCapaRadio(
                    titulo: 'Topográfico (OpenTopoMap)',
                    subtitulo: 'Curvas de nivel y relieve territorial',
                    valor: 'topo',
                    icono: Icons.terrain,
                    setModalState: setModalState,
                  ),

                  // Opción 3: Calles Claro (Esri Street - sin API Key)
                  _buildCapaRadio(
                    titulo: 'Calles Claro (Esri World Street)',
                    subtitulo: 'Cartografía limpia de carga rápida sin API Key',
                    valor: 'street',
                    icono: Icons.layers_outlined,
                    setModalState: setModalState,
                  ),

                  // Opción 4: Satelital HD
                  _buildCapaRadio(
                    titulo: 'Satélite HD (Esri World Imagery)',
                    subtitulo: 'Ortofoto aérea de alta resolución satelital',
                    valor: 'esri',
                    icono: Icons.satellite_alt,
                    setModalState: setModalState,
                  ),

                  // Opción 5: Lienzo Blanco (Sin mapa base)
                  _buildCapaRadio(
                    titulo: 'Lienzo Blanco (Sin fondo)',
                    subtitulo: 'Solo puntos y rutas sobre fondo blanco limpio',
                    valor: 'blanco',
                    icono: Icons.crop_square,
                    setModalState: setModalState,
                  ),

                  const Divider(height: 20),

                  // Capas Temáticas
                  SwitchListTile(
                    title: const Text('Mostrar Puntos de Suministro', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: const Text('Medidores de agua georreferenciados', style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67))),
                    value: _mostrarPuntosSuministro,
                    activeThumbColor: const Color(0xFF2E4636),
                    contentPadding: EdgeInsets.zero,
                    onChanged: (val) {
                      setModalState(() => _mostrarPuntosSuministro = val);
                      setState(() => _mostrarPuntosSuministro = val);
                    },
                  ),

                  if (_selectedItem != null) ...[
                    SwitchListTile(
                      title: const Text('Aislar solo predio seleccionado', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      subtitle: const Text('Oculta los demás puntos para máxima claridad', style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67))),
                      value: _soloSeleccionado,
                      activeThumbColor: const Color(0xFF2E4636),
                      contentPadding: EdgeInsets.zero,
                      onChanged: (val) {
                        setModalState(() => _soloSeleccionado = val);
                        setState(() => _soloSeleccionado = val);
                      },
                    ),
                  ],

                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E4636),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      child: const Text('Aplicar Cambios'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  },
);
}


  Widget _buildCapaRadio({
    required String titulo,
    required String subtitulo,
    required String valor,
    required IconData icono,
    required StateSetter setModalState,
  }) {
    final selected = _capaBase == valor;
    return InkWell(
      onTap: () {
        setModalState(() => _capaBase = valor);
        setState(() => _capaBase = valor);
      },
      borderRadius: BorderRadius.circular(6),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF2E4636).withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: selected ? const Color(0xFF2E4636) : const Color(0xFFE5E2D8)),
        ),
        child: Row(
          children: [
            Icon(icono, color: selected ? const Color(0xFF2E4636) : const Color(0xFF6B6E67), size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                      color: selected ? const Color(0xFF2E4636) : const Color(0xFF2C2D2A),
                    ),
                  ),
                  Text(subtitulo, style: const TextStyle(fontSize: 10, color: Color(0xFF6B6E67))),
                ],
              ),
            ),
            if (selected)
              const Icon(Icons.check_circle, color: Color(0xFF2E4636), size: 18)
            else
              const Icon(Icons.radio_button_unchecked, color: Color(0xFFC9C5B9), size: 18),
          ],
        ),
      ),
    );
  }

  void _mostrarFichaTecnica(Inmueble item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final canModify = ApiService.isAdmin || ApiService.isOperador;

        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCD8CC),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      item.tieneSuministro
                          ? 'CÓDIGO FIJO: ${item.codFijo}'
                          : 'PREDIO CATASTRAL: LOTE ${item.lote}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2C2D2A),
                      ),
                    ),
                  ),
                  _buildEstadoBadge(item.estado, item.estadoDesc, item.tieneSuministro),
                ],
              ),
              const Divider(height: 20),
              _buildFilaInfo('Titular / Predio:', item.nombre),
              _buildFilaInfo('Ubicación:', 'UV: ${item.uv} · Manzana: ${item.mza} · Lote: ${item.lote}'),
              _buildFilaInfo(
                'Coordenadas:',
                item.latitud != null && item.longitud != null
                    ? '${item.latitud!.toStringAsFixed(6)}, ${item.longitud!.toStringAsFixed(6)}'
                    : 'Sin georreferencia',
              ),
              if (item.fechaCambioEstado != null)
                _buildFilaInfo('Último Cambio:', item.fechaCambioEstado!),
              const SizedBox(height: 16),
              if (!canModify) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFDCD8CC)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_outline, size: 14, color: Color(0xFF6B6E67)),
                      SizedBox(width: 6),
                      Text(
                        'Modo Consulta: Solo lectura para rol Consultor.',
                        style: TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Cerrar Ficha'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFFFFF),
                    foregroundColor: const Color(0xFF4B4E47),
                    elevation: 0,
                    side: const BorderSide(color: Color(0xFFC9C5B9)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEstadoBadge(int estado, String desc, bool tieneSuministro) {
    Color bg;
    Color fg;

    if (!tieneSuministro) {
      bg = const Color(0xFFE5E7EB);
      fg = const Color(0xFF4B5563);
    } else {
      switch (estado) {
        case 1:
          bg = const Color(0xFFD1FAE5);
          fg = const Color(0xFF065F46);
          break;
        case 2:
          bg = const Color(0xFFFEF3C7);
          fg = const Color(0xFF92400E);
          break;
        case 3:
          bg = const Color(0xFFFEE2E2);
          fg = const Color(0xFF991B1B);
          break;
        default:
          bg = const Color(0xFFE5E7EB);
          fg = const Color(0xFF374151);
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(
        desc,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  Widget _buildFilaInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B6E67)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2C2D2A)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltroChip(String label, int estado, Color color) {
    final active = _estadoSeleccionado == estado;
    return GestureDetector(
      onTap: () {
        if (estado != 4) _pausarSimulacion();
        setState(() => _estadoSeleccionado = estado);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? color : Colors.white.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color, width: active ? 1.5 : 1),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(0, 1))],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: active ? Colors.white : color,
          ),
        ),
      ),
    );
  }

  void _seleccionarPuntoPorToque(LatLng tapLatLng) {
    if (!_mostrarPuntosSuministro || _estadoSeleccionado == 4 || _soloSeleccionado) return;
    Inmueble? best;
    double bestDist = 35.0; // metros máximos de tolerancia al toque
    for (final item in _inmuebles) {
      if (_estadoSeleccionado != 0 && item.estado != _estadoSeleccionado) continue;
      if (item.latitud == null || item.longitud == null) continue;
      final d = _haversineM(tapLatLng, LatLng(item.latitud!, item.longitud!));
      if (d < bestDist) {
        bestDist = d;
        best = item;
      }
    }
    if (best != null) {
      _mostrarFichaTecnica(best);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Determinar marcadores y círculos (todos los puntos filtrados sin recorte de 450)
    final List<Marker> markers = [];
    final List<CircleMarker> circlePoints = [];

    final target = _selectedItem;
    final bool hasTarget = target != null && target.latitud != null && target.longitud != null;

    if (_mostrarPuntosSuministro && _estadoSeleccionado != 4) {
      if (!_soloSeleccionado) {
        for (final item in _inmuebles) {
          if (_estadoSeleccionado != 0 && item.estado != _estadoSeleccionado) continue;

          if (_visibleBounds != null) {
            final pt = LatLng(item.latitud!, item.longitud!);
            if (!_visibleBounds!.contains(pt)) continue;
          }

          // Si es el target, lo dibujaremos de forma destacada después
          if (hasTarget &&
              item.latitud == target.latitud &&
              item.longitud == target.longitud) {
            continue;
          }

          final Color pointColor = item.estado == 2
              ? const Color(0xFFC27D38)
              : item.estado == 3
                  ? const Color(0xFFB84A39)
                  : item.estado == 4
                      ? const Color(0xFF7C3AED)
                      : item.estado == 5
                          ? const Color(0xFF4F524C)
                          : const Color(0xFF5E7A4A);

          circlePoints.add(
            CircleMarker(
              point: LatLng(item.latitud!, item.longitud!),
              radius: 5.5,
              useRadiusInMeter: false,
              color: pointColor,
              borderColor: Colors.white,
              borderStrokeWidth: 1.2,
            ),
          );
        }
      }
    }

    // PUNTOS DE RUTA ASIGNADA NUMERADOS (#1, #2, ...) SOLO EN MODO "MI RUTA"
    final String tipoActivo = (ApiService.isAdmin || ApiService.isOperador)
        ? ApiService.selectedTipoActividad
        : ((ApiService.isReconectador && !ApiService.isCortador) ? 'Reconexion' : 'Corte');
    final Color routeColor = tipoActivo == 'Reconexion'
        ? const Color(0xFF7C3AED)
        : const Color(0xFF1F382B);
    final bool verMiRuta = _estadoSeleccionado == 4 && _miRuta.isNotEmpty;
    final simState = _estadoSimulacionActual();

    if (verMiRuta) {
      for (final orden in _miRuta) {
        final pt = LatLng(orden.destinoLat, orden.destinoLon);
        final st = orden.estadoOrden;
        final Color stopPinColor = (st == 'Cortado' || st == 'Reconectado')
            ? const Color(0xFF15803D)
            : (st == 'Observado' ? const Color(0xFFDC2626) : routeColor);
        markers.add(
          Marker(
            point: pt,
            width: 30,
            height: 30,
            child: GestureDetector(
              onTap: () async {
                final actualizado = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => EjecucionOrdenScreen(orden: orden)),
                );
                if (actualizado == true) _cargarPuntos();
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: stopPinColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 1))],
                ),
                child: Text(
                  '${orden.ordenSecuencia}',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        );
      }

      if (_rutaVialCoords.length >= 2) {
        markers.add(
          Marker(
            point: simState.pos,
            width: 24,
            height: 24,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 6)],
              ),
            ),
          ),
        );
      }
    }

    // SI HAY UN PREDIO SELECCIONADO, DIBUJAR EL PIN DESTACADO CON GLOW Y LLAMADA
    if (hasTarget) {
      markers.add(
        Marker(
          point: LatLng(target.latitud!, target.longitud!),
          width: 160,
          height: 85,
          alignment: Alignment.topCenter,
          child: GestureDetector(
            onTap: () => _mostrarFichaTecnica(target),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Etiqueta flotante superior
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF24382B), // Dark slate
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFFE2DFD6), width: 1),
                    boxShadow: const [
                      BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(0, 2)),
                    ],
                  ),
                  child: Text(
                    target.tieneSuministro
                        ? 'Cód: ${target.codFijo} · ${target.nombre}'
                        : 'PREDIO: Lote ${target.lote} (Mz. ${target.mza})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 2),

                // Icono de Pin Gigante Rojo/Dorado
                Stack(
                  alignment: Alignment.center,
                  children: [
                    // Anillo de brillo/beacon
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626).withValues(alpha: 0.25),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const Icon(
                      Icons.location_on,
                      color: Color(0xFFDC2626),
                      size: 38,
                      shadows: [
                        Shadow(color: Colors.black45, blurRadius: 6, offset: Offset(0, 3)),
                      ],
                    ),
                    const Positioned(
                      top: 6,
                      child: Icon(
                        Icons.circle,
                        color: Colors.white,
                        size: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selectedItem != null ? 'Ubicación de Predio' : 'Visor Cartográfico',
          style: const TextStyle(color: Color(0xFF2C2D2A), fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF2C2D2A),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: InkWell(
              onTap: () => setState(() => _modo3D = !_modo3D),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _modo3D ? const Color(0xFF2E4636) : const Color(0xFFF5F3EC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _modo3D ? const Color(0xFF2E4636) : const Color(0xFFC89D3C)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _modo3D ? Icons.view_in_ar : Icons.map_outlined,
                      size: 15,
                      color: _modo3D ? Colors.white : const Color(0xFF2E4636),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _modo3D ? '3D' : '2D',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _modo3D ? Colors.white : const Color(0xFF2E4636),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.layers_outlined),
            tooltip: 'Cambiar capa / modo 2D-3D',
            onPressed: _abrirSelectorCapas,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _cargarPuntos,
            tooltip: 'Recargar puntos',
          ),
        ],
      ),
      body: Stack(
        children: [
          if (_modo3D)
            Positioned.fill(
              child: Map3DEmbed(
                embedUrl: _buildEmbed3DUrl(),
                isOfflineMode: ApiService.isOfflineMode,
              ),
            )
          else
            Container(
              color: _capaBase == 'blanco' ? Colors.white : const Color(0xFFF5F3EC),
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _center,
                  initialZoom: _selectedItem != null ? 17.5 : 14.5,
                  minZoom: 10,
                  maxZoom: 19,
                  backgroundColor: _capaBase == 'blanco' ? Colors.white : const Color(0xFFE5E2D8),
                  onTap: (_, latLng) => _seleccionarPuntoPorToque(latLng),
                  onMapEvent: (event) {
                    if (event is MapEventMoveEnd || event is MapEventScrollWheelZoom) {
                      setState(() {
                        _visibleBounds = event.camera.visibleBounds;
                      });
                    }
                  },
                ),
                children: [
                  if (_capaBase != 'blanco')
                    TileLayer(
                      key: ValueKey(_capaBase),
                      urlTemplate: _getUrlTemplate(),
                      userAgentPackageName: 'com.uagrm.hidroredsig',
                      maxZoom: 19,
                      maxNativeZoom: _capaBase == 'topo' ? 17 : 18,
                    ),
                  if (circlePoints.isNotEmpty)
                    CircleLayer(circles: circlePoints),
                  if (verMiRuta && _rutaVialCoords.length >= 2)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: _rutaVialCoords,
                          color: routeColor.withValues(alpha: 0.78),
                          strokeWidth: 4.5,
                        ),
                        for (final orden in _miRuta)
                          if (orden.accesoCalleLat != null && orden.accesoCalleLon != null)
                            Polyline(
                              points: [
                                LatLng(orden.accesoCalleLat!, orden.accesoCalleLon!),
                                LatLng(orden.destinoLat, orden.destinoLon),
                              ],
                              color: routeColor.withValues(alpha: 0.7),
                              strokeWidth: 2.0,
                              pattern: StrokePattern.dashed(segments: const [6, 4]),
                            ),
                        if (simState.trail.length >= 2)
                          Polyline(
                            points: simState.trail,
                            color: const Color(0xFF10B981),
                            strokeWidth: 5.5,
                          ),
                      ],
                    ),
                  MarkerLayer(markers: markers),
                ],
              ),
            ),

          // Barra Superior de Filtros (y Controles Flotantes 2D)
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (_selectedItem != null) ...[
                    GestureDetector(
                      onTap: () => setState(() => _soloSeleccionado = !_soloSeleccionado),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _soloSeleccionado ? const Color(0xFFDC2626) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFDC2626), width: 1.5),
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(0, 1))],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _soloSeleccionado ? Icons.filter_center_focus : Icons.scatter_plot,
                              size: 14,
                              color: _soloSeleccionado ? Colors.white : const Color(0xFFDC2626),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _soloSeleccionado ? 'Solo este lote' : 'Ver todos',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _soloSeleccionado ? Colors.white : const Color(0xFFDC2626),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  _buildFiltroChip('Todos', 0, const Color(0xFF2E4636)),
                  const SizedBox(width: 6),
                  _buildFiltroChip('Normal', 1, const Color(0xFF5E7A4A)),
                  const SizedBox(width: 6),
                  _buildFiltroChip('Para Corte', 2, const Color(0xFFC27D38)),
                  const SizedBox(width: 6),
                  _buildFiltroChip('Cortados', 3, const Color(0xFFB84A39)),
                  if (_miRuta.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () {
                        setState(() => _estadoSeleccionado = 4);
                        WidgetsBinding.instance.addPostFrameCallback((_) => _encuadrarRuta());
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _estadoSeleccionado == 4 ? routeColor : Colors.white.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: routeColor, width: _estadoSeleccionado == 4 ? 1.5 : 1),
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 2, offset: Offset(0, 1))],
                        ),
                        child: Text(
                          'Mi Ruta (${_miRuta.length})',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _estadoSeleccionado == 4 ? Colors.white : routeColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Indicador de Capa Activa (Topográfico / Satelital / Calles) en modo 2D
          if (!_modo3D)
            Positioned(
            top: 48,
            left: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _capaBase == 'esri'
                        ? Icons.satellite_alt
                        : (_capaBase == 'street' ? Icons.layers_outlined : Icons.map),
                    color: Colors.white,
                    size: 13,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    (_modo3D ? 'Vista 3D · ' : 'Vista 2D · ') +
                        (_capaBase == 'esri'
                            ? 'Satélite HD'
                            : (_capaBase == 'topo'
                                ? 'OpenTopoMap'
                                : (_capaBase == 'street'
                                    ? 'Esri Street'
                                    : (_capaBase == 'blanco' ? 'Lienzo Blanco' : 'OpenStreetMap')))),
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),

          if (_loading)
            Positioned(
              top: 75,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: const Color(0xFFC9C5B9)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 8),
                    Text('Cargando geodatos...', style: TextStyle(fontSize: 11)),
                  ],
                ),
              ),
            ),

          // BARRA FLOTANTE DE SIMULACION DE RECORRIDO (CUANDO ESTA EN "MI RUTA")
          if (_selectedItem == null && verMiRuta && _rutaVialCoords.length >= 2)
            Positioned(
              bottom: 16,
              left: 12,
              right: 74,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF111827).withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF2E4636), width: 1.5),
                  boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 3))],
                ),
                child: Row(
                  children: [
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                      style: IconButton.styleFrom(
                        backgroundColor: _simPlaying ? const Color(0xFFD97706) : const Color(0xFF2E4636),
                        foregroundColor: Colors.white,
                      ),
                      tooltip: _simPlaying ? 'Pausar simulación' : 'Simular recorrido',
                      icon: Icon(_simPlaying ? Icons.pause : Icons.play_arrow, size: 20),
                      onPressed: _toggleSimulacion,
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                      color: Colors.white70,
                      tooltip: 'Reiniciar recorrido',
                      icon: const Icon(Icons.replay, size: 18),
                      onPressed: _reiniciarSimulacion,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _simPlaying
                                ? 'Simulando ruta vial (${_totalDistM > 0 ? ((_simDistM / _totalDistM) * 100).round() : 0}%)'
                                : 'Ruta dbo.Vias (${_totalDistM.round()} m)',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: _totalDistM > 0 ? (_simDistM / _totalDistM).clamp(0.0, 1.0) : 0.0,
                              minHeight: 5,
                              backgroundColor: Colors.white24,
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF10B981)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _ciclarVelocidad,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${_simSpeedMult.toInt()}x',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // TARJETA INFORMATIVA FLOTANTE INFERIOR DEL LOTE SELECCIONADO
          if (_selectedItem != null)
            Positioned(
              bottom: 16,
              left: 14,
              right: 70,
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: Color(0xFFDC2626), width: 1.2),
                ),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              _selectedItem!.displayTitle,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF2C2D2A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _buildEstadoBadge(
                            _selectedItem!.estado,
                            _selectedItem!.estadoDesc,
                            _selectedItem!.tieneSuministro,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'UV: ${_selectedItem!.uv} · Manzana: ${_selectedItem!.mza} · Lote: ${_selectedItem!.lote}',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF6B6E67)),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _mostrarFichaTecnica(_selectedItem!),
                              icon: const Icon(Icons.info_outline, size: 14),
                              label: const Text('Ficha Detallada', style: TextStyle(fontSize: 11)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2E4636),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.my_location, size: 20, color: Color(0xFF2E4636)),
                            tooltip: 'Re-centrar en este lote',
                            onPressed: () {
                              if (_selectedItem!.latitud != null && _selectedItem!.longitud != null) {
                                _mapController.move(
                                  LatLng(_selectedItem!.latitud!, _selectedItem!.longitud!),
                                  18.0,
                                );
                              }
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18, color: Color(0xFF8C9086)),
                            tooltip: 'Descartar selección',
                            onPressed: () {
                              setState(() {
                                _selectedItem = null;
                                _soloSeleccionado = false;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Botones Flotantes de Control (solo en modo 2D nativo; en 3D usa los controles MapLibre)
          if (!_modo3D)
            Positioned(
            bottom: 20,
            right: 15,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Botón selector de estilo de mapa (Igual a la Web)
                FloatingActionButton.small(
                  heroTag: 'btnLayers',
                  backgroundColor: const Color(0xFF2E4636),
                  foregroundColor: Colors.white,
                  tooltip: 'Cambiar estilo de mapa',
                  onPressed: _abrirSelectorCapas,
                  child: const Icon(Icons.layers),
                ),
                const SizedBox(height: 10),
                FloatingActionButton.small(
                  heroTag: 'btnZoomIn',
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF2C2D2A),
                  onPressed: () {
                    _mapController.move(_mapController.camera.center, _mapController.camera.zoom + 1);
                  },
                  child: const Icon(Icons.add),
                ),
                const SizedBox(height: 6),
                FloatingActionButton.small(
                  heroTag: 'btnZoomOut',
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF2C2D2A),
                  onPressed: () {
                    _mapController.move(_mapController.camera.center, _mapController.camera.zoom - 1);
                  },
                  child: const Icon(Icons.remove),
                ),
                const SizedBox(height: 6),
                FloatingActionButton.small(
                  heroTag: 'btnReset',
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF2E4636),
                  onPressed: () {
                    _mapController.move(const LatLng(-16.377, -60.963), 14.5);
                  },
                  child: const Icon(Icons.fullscreen),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _buildEmbed3DUrl() {
    final tipo = (ApiService.isAdmin || ApiService.isOperador)
        ? ApiService.selectedTipoActividad
        : ((ApiService.isReconectador && !ApiService.isCortador) ? 'Reconexion' : 'Corte');
    final params = <String, String>{
      'estado': _estadoSeleccionado.toString(),
      if (ApiService.currentUserSession?.login != null)
        'usuario': ApiService.currentUserSession!.login,
      'tipo': tipo,
      if (ApiService.selectedAsignacionId != null)
        'idAsignacion': ApiService.selectedAsignacionId.toString(),
    };
    if (_selectedItem != null && _selectedItem!.latitud != null && _selectedItem!.longitud != null) {
      params['lat'] = _selectedItem!.latitud!.toString();
      params['lon'] = _selectedItem!.longitud!.toString();
      if (_selectedItem!.codFijo != null) {
        params['codFijo'] = _selectedItem!.codFijo!.toString();
      }
    }
    return Uri.parse('${ApiService.activeServerUrl}/Mapa/Embed3D')
        .replace(queryParameters: params)
        .toString();
  }
}
