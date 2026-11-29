import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/orden_trabajo.dart';
import '../services/api_service.dart';

class EjecucionOrdenScreen extends StatefulWidget {
  final OrdenTrabajo orden;

  const EjecucionOrdenScreen({super.key, required this.orden});

  @override
  State<EjecucionOrdenScreen> createState() => _EjecucionOrdenScreenState();
}

class _EjecucionOrdenScreenState extends State<EjecucionOrdenScreen> {
  late TextEditingController _avanceController;
  late TextEditingController _obsController;
  late String _resultado;
  double? _ubicacionActualLat;
  double? _ubicacionActualLon;
  double _precisionM = 0.0;
  double? _distanciaMetros;
  bool _gpsCapturadoEnSitio = false;
  bool _obteniendoGps = false;
  bool _guardando = false;
  final List<String> _fotosBase64 = [];
  final ImagePicker _picker = ImagePicker();

  bool get _esReconexion => widget.orden.tipoActividad == 'Reconexion';
  String get _accionPrincipal => _esReconexion ? 'Reconectado' : 'Cortado';

  @override
  void initState() {
    super.initState();
    _avanceController = TextEditingController(
      text: widget.orden.avanceMedidor != null ? widget.orden.avanceMedidor.toString() : '',
    );
    _obsController = TextEditingController(text: widget.orden.observacion ?? '');
    _resultado = widget.orden.resultado.isNotEmpty ? widget.orden.resultado : _accionPrincipal;
    _fotosBase64.addAll(widget.orden.fotosEvidencia);
  }

  @override
  void dispose() {
    _avanceController.dispose();
    _obsController.dispose();
    super.dispose();
  }

  Future<void> _refrescarGps() async {
    setState(() => _obteniendoGps = true);
    try {
      final servicioActivo = await Geolocator.isLocationServiceEnabled();
      if (!servicioActivo) {
        throw Exception('Active el servicio de ubicación (GPS) del dispositivo.');
      }

      var permiso = await Geolocator.checkPermission();
      if (permiso == LocationPermission.denied) {
        permiso = await Geolocator.requestPermission();
      }
      if (permiso == LocationPermission.denied || permiso == LocationPermission.deniedForever) {
        throw Exception('Permiso de ubicación GPS denegado.');
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      final dist = Geolocator.distanceBetween(
        pos.latitude,
        pos.longitude,
        widget.orden.destinoLat,
        widget.orden.destinoLon,
      );

      if (!mounted) return;
      setState(() {
        _ubicacionActualLat = pos.latitude;
        _ubicacionActualLon = pos.longitude;
        _precisionM = pos.accuracy;
        _distanciaMetros = dist;
        _gpsCapturadoEnSitio = true;
        _obteniendoGps = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'GPS obtenido (precisión ${pos.accuracy.toStringAsFixed(1)} m · distancia al destino ${dist.toStringAsFixed(0)} m).',
          ),
          backgroundColor: const Color(0xFF0F6856),
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _obteniendoGps = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo obtener GPS: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _abrirNavegacionGoogleMaps() async {
    final destLat = widget.orden.destinoLat;
    final destLon = widget.orden.destinoLon;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$destLat,$destLon',
    );

    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se pudo abrir la aplicación de mapas para navegar.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _tomarFotografia() async {
    if (_fotosBase64.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Máximo de 3 fotografías alcanzado.')),
      );
      return;
    }

    try {
      final XFile? foto = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1280,
      );
      if (foto == null) return;

      final bytes = await foto.readAsBytes();
      final b64 = base64Encode(bytes);
      if (!mounted) return;
      setState(() {
        _fotosBase64.add(b64);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al abrir la cámara: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _guardarResultado() async {
    if (!_gpsCapturadoEnSitio || _ubicacionActualLat == null || _ubicacionActualLon == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debe presionar OBTENER GPS en el sitio antes de guardar la orden u observación.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_resultado == 'Observado' && _obsController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debe registrar una observación cuando el resultado es Observado (ej. Casa cerrada).'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    int? avance = int.tryParse(_avanceController.text.trim());
    if (_resultado != 'Observado' && (avance == null || avance <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingrese una lectura válida del medidor.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _guardando = true);

    final (ok, mensajeServidor) = await ApiService.ejecutarOrdenCorte(
      idDetalle: widget.orden.idDetalle,
      codFijo: widget.orden.codFijo,
      estadoOrden: _resultado,
      lecturaMedidor: avance,
      observacion: _obsController.text.trim(),
      latitudGPS: _ubicacionActualLat!,
      longitudGPS: _ubicacionActualLon!,
      precisionGPS: _precisionM,
      fotosBase64: _fotosBase64,
    );

    if (!mounted) return;
    setState(() => _guardando = false);

    if (ok) {
      widget.orden.estadoOrden = _resultado;
      widget.orden.avanceMedidor = avance;
      widget.orden.observacion = _obsController.text.trim();
      widget.orden.fotosEvidencia = List.from(_fotosBase64);

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Orden Registrada', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text(mensajeServidor),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F6856),
                foregroundColor: Colors.white,
              ),
              child: const Text('Continuar a la Bandeja'),
            ),
          ],
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(mensajeServidor),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F6856),
        foregroundColor: Colors.white,
        elevation: 1,
        title: Text(
          'Orden ${widget.orden.ordenSecuencia} · ${widget.orden.tipoActividad}',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Datos del Abonado
            Card(
              elevation: 1,
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'DATOS DEL ABONADO',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.orden.nombreTitular,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Código fijo: ${widget.orden.codFijo}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F6856),
                        fontFamily: 'monospace',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Tarjeta Ubicación y Distancia
            Card(
              elevation: 1,
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'UBICACIÓN Y DISTANCIA',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.flag, size: 16, color: Color(0xFFDC2626)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Destino: ${widget.orden.destinoLat.toStringAsFixed(6)}, ${widget.orden.destinoLon.toStringAsFixed(6)}',
                            style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: Color(0xFF1E293B)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.my_location,
                          size: 16,
                          color: _gpsCapturadoEnSitio ? const Color(0xFF0F6856) : const Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            _gpsCapturadoEnSitio && _ubicacionActualLat != null
                                ? 'Actual: ${_ubicacionActualLat!.toStringAsFixed(6)}, ${_ubicacionActualLon!.toStringAsFixed(6)} · Precisión ${_precisionM.toStringAsFixed(1)} m'
                                : 'Actual: Pendiente de lectura GPS en sitio',
                            style: TextStyle(
                              fontSize: 12,
                              fontFamily: 'monospace',
                              color: _gpsCapturadoEnSitio ? const Color(0xFF0F6856) : const Color(0xFFB45309),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_distanciaMetros != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.straighten, size: 16, color: Color(0xFF2563EB)),
                          const SizedBox(width: 6),
                          Text(
                            'Distancia al destino: ${_distanciaMetros!.toStringAsFixed(1)} m',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF2563EB),
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _obteniendoGps ? null : _refrescarGps,
                            icon: _obteniendoGps
                                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                                : const Icon(Icons.gps_fixed, size: 16),
                            label: const Text('OBTENER GPS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF0F6856),
                              side: const BorderSide(color: Color(0xFF0F6856)),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _abrirNavegacionGoogleMaps,
                            icon: const Icon(Icons.navigation, size: 16),
                            label: const Text('NAVEGAR', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Formulario de Registro de la Intervención
            Card(
              elevation: 1,
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'REGISTRO DE LA INTERVENCIÓN',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF64748B),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text('Lectura actual del medidor:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _avanceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Ej. 1229',
                        isDense: true,
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text('Resultado de la orden:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    Row(
                      children: [
                        Expanded(
                          child: RadioListTile<String>(
                            title: Text(_accionPrincipal, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            value: _accionPrincipal,
                            groupValue: _resultado,
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            activeColor: _esReconexion ? const Color(0xFF0F6856) : const Color(0xFFDC2626),
                            onChanged: (val) => setState(() => _resultado = val!),
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<String>(
                            title: const Text('Observado', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            value: 'Observado',
                            groupValue: _resultado,
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            activeColor: const Color(0xFFF59E0B),
                            onChanged: (val) => setState(() => _resultado = val!),
                          ),
                        ),
                      ],
                    ),
                    const Text('Observación / Nota de campo:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _obsController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        hintText: 'Ej. Casa cerrada, medidor inaccesible...',
                        isDense: true,
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Sección de Evidencia Fotográfica
            Card(
              elevation: 1,
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'EVIDENCIA FOTOGRÁFICA',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF64748B),
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          'Fotografías: ${_fotosBase64.length}/3',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F6856)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_fotosBase64.isNotEmpty) ...[
                      Row(
                        children: _fotosBase64.asMap().entries.map((entry) {
                          final bytes = base64Decode(entry.value);
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.memory(
                                    bytes,
                                    width: 68,
                                    height: 68,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: GestureDetector(
                                    onTap: () => setState(() => _fotosBase64.removeAt(entry.key)),
                                    child: Container(
                                      color: Colors.black54,
                                      padding: const EdgeInsets.all(2),
                                      child: const Icon(Icons.close, size: 12, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _tomarFotografia,
                        icon: const Icon(Icons.camera_alt, size: 18),
                        label: const Text('TOMAR FOTOGRAFÍA', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F6856),
                          side: const BorderSide(color: Color(0xFF0F6856)),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: _guardando ? null : _guardarResultado,
                icon: _guardando
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  _guardando
                      ? 'GUARDANDO EN SERVIDOR...'
                      : (_esReconexion ? 'GUARDAR RESULTADO DE RECONEXIÓN' : 'GUARDAR RESULTADO DEL CORTE'),
                  style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.6),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F6856),
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
