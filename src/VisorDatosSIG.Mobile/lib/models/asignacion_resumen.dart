import 'orden_trabajo.dart';

class AsignacionResumen {
  final int idAsignacion;
  final int idUsuario;
  final String usuarioTecnico;
  final String nombreTecnico;
  final String tipoActividad;
  final String fechaAsignacion;
  final String? fechaInicio;
  final String? fechaFin;
  final String estado;
  final int totalPuntos;
  final int completados;
  final int pendientes;
  final int observados;
  final double distanciaTotalM;
  final double puntoPartidaLat;
  final double puntoPartidaLon;

  const AsignacionResumen({
    required this.idAsignacion,
    required this.idUsuario,
    required this.usuarioTecnico,
    required this.nombreTecnico,
    required this.tipoActividad,
    required this.fechaAsignacion,
    this.fechaInicio,
    this.fechaFin,
    required this.estado,
    required this.totalPuntos,
    required this.completados,
    required this.pendientes,
    required this.observados,
    required this.distanciaTotalM,
    required this.puntoPartidaLat,
    required this.puntoPartidaLon,
  });

  factory AsignacionResumen.fromJson(Map<String, dynamic> json) {
    return AsignacionResumen(
      idAsignacion: (json['idAsignacion'] ?? json['IdAsignacion'] ?? 0) as int,
      idUsuario: (json['idUsuario'] ?? json['IdUsuario'] ?? 0) as int,
      usuarioTecnico: (json['usuarioTecnico'] ?? json['UsuarioTecnico'] ?? '').toString(),
      nombreTecnico: (json['nombreTecnico'] ?? json['NombreTecnico'] ?? '').toString(),
      tipoActividad: (json['tipoActividad'] ?? json['TipoActividad'] ?? 'Corte').toString(),
      fechaAsignacion: (json['fechaAsignacion'] ?? json['FechaAsignacion'] ?? '').toString(),
      fechaInicio: json['fechaInicio']?.toString() ?? json['FechaInicio']?.toString(),
      fechaFin: json['fechaFin']?.toString() ?? json['FechaFin']?.toString(),
      estado: (json['estado'] ?? json['Estado'] ?? 'Pendiente').toString(),
      totalPuntos: ((json['totalPuntos'] ?? json['TotalPuntos'] ?? 0) as num).toInt(),
      completados: ((json['completados'] ?? json['Completados'] ?? 0) as num).toInt(),
      pendientes: ((json['pendientes'] ?? json['Pendientes'] ?? 0) as num).toInt(),
      observados: ((json['observados'] ?? json['Observados'] ?? 0) as num).toInt(),
      distanciaTotalM: ((json['distanciaTotalM'] ?? json['DistanciaTotalM'] ?? 0) as num).toDouble(),
      puntoPartidaLat: ((json['puntoPartidaLat'] ?? json['PuntoPartidaLat'] ?? -16.37971) as num).toDouble(),
      puntoPartidaLon: ((json['puntoPartidaLon'] ?? json['PuntoPartidaLon'] ?? -60.96092) as num).toDouble(),
    );
  }
}

class AsignacionDetalle {
  final AsignacionResumen asignacion;
  final List<OrdenTrabajo> puntos;
  final List<List<double>> coordenadasRuta;
  final double distanciaTotalM;

  const AsignacionDetalle({
    required this.asignacion,
    required this.puntos,
    required this.coordenadasRuta,
    required this.distanciaTotalM,
  });
}
