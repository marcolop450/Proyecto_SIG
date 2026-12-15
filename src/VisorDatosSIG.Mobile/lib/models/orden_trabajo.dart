class OrdenTrabajo {
  final int idDetalle;
  final int ordenSecuencia;
  final int codFijo;
  final String nombreTitular;
  final double destinoLat;
  final double destinoLon;
  final double? accesoCalleLat;
  final double? accesoCalleLon;
  final String tipoActividad; // 'Corte' o 'Reconexion'
  String estadoOrden; // 'Pendiente', 'Cortado', 'Observado', 'Reconectado'
  final String estadoRuta;
  double? ubicacionActualLat;
  double? ubicacionActualLon;
  double? precisionGps;
  int? avanceMedidor;
  String resultado; // 'Cortado', 'Reconectado', 'Observado'
  String? observacion;
  List<String> fotosEvidencia;

  OrdenTrabajo({
    required this.idDetalle,
    required this.ordenSecuencia,
    required this.codFijo,
    required this.nombreTitular,
    required this.destinoLat,
    required this.destinoLon,
    this.accesoCalleLat,
    this.accesoCalleLon,
    this.tipoActividad = 'Corte',
    this.estadoOrden = 'Pendiente',
    this.estadoRuta = 'Pendiente de visita',
    this.ubicacionActualLat,
    this.ubicacionActualLon,
    this.precisionGps,
    this.avanceMedidor,
    String? resultado,
    this.observacion,
    List<String>? fotosEvidencia,
  })  : resultado = resultado ?? (tipoActividad == 'Reconexion' ? 'Reconectado' : 'Cortado'),
        fotosEvidencia = fotosEvidencia ?? [];

  factory OrdenTrabajo.fromJson(Map<String, dynamic> json, {String tipoActividad = 'Corte'}) {
    final accLat = (json['accesoCalleLat'] ?? json['AccesoCalleLat']) as num?;
    final accLon = (json['accesoCalleLon'] ?? json['AccesoCalleLon']) as num?;
    return OrdenTrabajo(
      idDetalle: json['idDetalle'] ?? json['IdDetalle'] ?? 0,
      ordenSecuencia: json['ordenSecuencia'] ?? json['OrdenSecuencia'] ?? 1,
      codFijo: json['codFijo'] ?? json['CodFijo'] ?? 0,
      nombreTitular: json['nombreTitular'] ?? json['NombreTitular'] ?? 'TITULAR SIN NOMBRE',
      destinoLat: (json['latitud'] ?? json['Latitud'] ?? json['destinoLat'] ?? -16.378061).toDouble(),
      destinoLon: (json['longitud'] ?? json['Longitud'] ?? json['destinoLon'] ?? -60.965210).toDouble(),
      accesoCalleLat: accLat != null && accLat != 0 ? accLat.toDouble() : null,
      accesoCalleLon: accLon != null && accLon != 0 ? accLon.toDouble() : null,
      tipoActividad: tipoActividad,
      estadoOrden: json['estado'] ?? json['Estado'] ?? 'Pendiente',
      estadoRuta: 'Orden en secuencia Dijkstra',
      avanceMedidor: json['lecturaMedidor'] ?? json['LecturaMedidor'],
      observacion: json['observacion'] ?? json['Observacion'],
    );
  }
}
