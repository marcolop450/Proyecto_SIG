class Inmueble {
  final int idLote;
  final int? idCodigo;
  final int? codFijo;
  final String nombre;
  final int estado;
  final bool tieneSuministro;
  final String estadoDesc;
  final String? fechaCambioEstado;
  final String uv;
  final String mza;
  final String lote;
  final double? latitud;
  final double? longitud;

  Inmueble({
    required this.idLote,
    this.idCodigo,
    this.codFijo,
    required this.nombre,
    required this.estado,
    required this.tieneSuministro,
    required this.estadoDesc,
    this.fechaCambioEstado,
    required this.uv,
    required this.mza,
    required this.lote,
    this.latitud,
    this.longitud,
  });

  String get displayTitle {
    if (tieneSuministro && codFijo != null && codFijo! > 0) {
      return 'Cód. $codFijo · $nombre';
    }
    return 'Predio Catastral · Lote $lote';
  }

  String get displaySubtitle {
    return 'UV: $uv · Manzana: $mza · Lote: $lote';
  }

  String get displayTipo {
    if (tieneSuministro) {
      return 'Suministro Activo ($estadoDesc)';
    }
    return 'Terreno Baldío / Sin Suministro';
  }

  Inmueble copyWith({
    int? idLote,
    int? idCodigo,
    int? codFijo,
    String? nombre,
    int? estado,
    bool? tieneSuministro,
    String? estadoDesc,
    String? fechaCambioEstado,
    String? uv,
    String? mza,
    String? lote,
    double? latitud,
    double? longitud,
  }) {
    return Inmueble(
      idLote: idLote ?? this.idLote,
      idCodigo: idCodigo ?? this.idCodigo,
      codFijo: codFijo ?? this.codFijo,
      nombre: nombre ?? this.nombre,
      estado: estado ?? this.estado,
      tieneSuministro: tieneSuministro ?? this.tieneSuministro,
      estadoDesc: estadoDesc ?? this.estadoDesc,
      fechaCambioEstado: fechaCambioEstado ?? this.fechaCambioEstado,
      uv: uv ?? this.uv,
      mza: mza ?? this.mza,
      lote: lote ?? this.lote,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
    );
  }

  factory Inmueble.fromJson(Map<String, dynamic> json) {
    final rawLote = (json['nroLote'] ?? json['lote'] ?? json['NroLote'] ?? json['Lote']) as String?;
    final rawUv = (json['uv'] ?? json['UV']) as String?;
    final rawMza = (json['mza'] ?? json['MZA']) as String?;
    final tieneSum = (json['tieneSuministro'] ?? json['TieneSuministro']) as bool? ?? false;
    final rawNombre = (json['nombre'] ?? json['Nombre']) as String?;
    final codF = (json['codFijo'] ?? json['CodFijo']) as int?;

    String nombreFinal;
    if (rawNombre != null && rawNombre.trim().isNotEmpty && !rawNombre.startsWith('(Sin Suministro')) {
      nombreFinal = rawNombre.trim();
    } else if (tieneSum) {
      nombreFinal = 'Suministro Registrado';
    } else {
      nombreFinal = 'Terreno Baldío / Sin Suministro';
    }

    return Inmueble(
      idLote: (json['idLote'] ?? json['IdLote']) as int? ?? 0,
      idCodigo: (json['idCodigo'] ?? json['IdCodigo']) as int?,
      codFijo: codF,
      nombre: nombreFinal,
      estado: (json['estado'] ?? json['Estado']) as int? ?? 0,
      tieneSuministro: tieneSum,
      estadoDesc: (json['estadoDesc'] ?? json['EstadoDesc']) as String? ?? (tieneSum ? 'Normal' : 'Sin Suministro'),
      fechaCambioEstado: (json['fechaCambioEstado'] ?? json['FechaCambioEstado']) as String?,
      uv: (rawUv != null && rawUv.trim().isNotEmpty) ? rawUv.trim() : 'S/UV',
      mza: (rawMza != null && rawMza.trim().isNotEmpty) ? rawMza.trim() : 'S/MZA',
      lote: (rawLote != null && rawLote.trim().isNotEmpty) ? rawLote.trim() : 'S/L',
      latitud: (json['latitud'] ?? json['Latitud'] as num?)?.toDouble(),
      longitud: (json['longitud'] ?? json['Longitud'] as num?)?.toDouble(),
    );
  }
}
