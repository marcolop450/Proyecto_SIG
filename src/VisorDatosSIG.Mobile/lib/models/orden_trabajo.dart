class OrdenTrabajo {
  final int idDetalle;
  final int ordenSecuencia;
  final int codFijo;
  final String nombreTitular;
  final double destinoLat;
  final double destinoLon;
  String estadoOrden; // 'Pendiente', 'Cortado', 'Observado', 'Reconectado'
  final String estadoRuta;
  double? ubicacionActualLat;
  double? ubicacionActualLon;
  double? precisionGps;
  int? avanceMedidor;
  String resultado; // 'Cortado', 'Observado'
  String? observacion;
  List<String> fotosEvidencia;

  OrdenTrabajo({
    required this.idDetalle,
    required this.ordenSecuencia,
    required this.codFijo,
    required this.nombreTitular,
    required this.destinoLat,
    required this.destinoLon,
    this.estadoOrden = 'Pendiente',
    this.estadoRuta = 'Traslado pendiente de cálculo',
    this.ubicacionActualLat = -16.409114,
    this.ubicacionActualLon = -60.956916,
    this.precisionGps = 4.0,
    this.avanceMedidor,
    this.resultado = 'Cortado',
    this.observacion,
    List<String>? fotosEvidencia,
  }) : fotosEvidencia = fotosEvidencia ?? [];

  factory OrdenTrabajo.fromJson(Map<String, dynamic> json) {
    return OrdenTrabajo(
      idDetalle: json['idDetalle'] ?? json['IdDetalle'] ?? 1,
      ordenSecuencia: json['ordenSecuencia'] ?? json['OrdenSecuencia'] ?? 1,
      codFijo: json['codFijo'] ?? json['CodFijo'] ?? 1702,
      nombreTitular: json['nombreTitular'] ?? json['NombreTitular'] ?? 'ESPINOZA ETANISLAO',
      destinoLat: (json['latitud'] ?? json['Latitud'] ?? json['destinoLat'] ?? -16.378061).toDouble(),
      destinoLon: (json['longitud'] ?? json['Longitud'] ?? json['destinoLon'] ?? -60.965210).toDouble(),
      estadoOrden: json['estado'] ?? json['Estado'] ?? 'Pendiente',
      estadoRuta: 'Traslado pendiente de cálculo',
      avanceMedidor: json['lecturaMedidor'] ?? json['LecturaMedidor'],
      observacion: json['observacion'] ?? json['Observacion'],
    );
  }
}
