/// Document types a carrier uploads for verification. The names are the
/// values stored in `documentos.tipo`.
enum TipoDocumento {
  dniFrente('dni_frente'),
  dniDorso('dni_dorso'),
  selfie('selfie'),
  cedula('cedula'),
  seguro('seguro'),
  vtv('vtv');

  const TipoDocumento(this.dbValue);

  final String dbValue;
}

/// Review state, shared by `transportistas.verificacion` and
/// `documentos.estado`.
enum EstadoVerificacion {
  sinIniciar('sin_iniciar'),
  enRevision('en_revision'),
  aprobado('aprobado'),
  rechazado('rechazado');

  const EstadoVerificacion(this.dbValue);

  final String dbValue;

  static EstadoVerificacion from(String value) =>
      values.firstWhere((e) => e.dbValue == value);
}

/// A carrier's own verification row (`mi_transportista()`), including the
/// columns hidden from the plain `transportistas` select.
class Transportista {
  const Transportista({
    required this.verificacion,
    this.motivoRechazo,
    required this.enServicio,
    required this.trabajosCompletados,
  });

  factory Transportista.fromJson(Map<String, dynamic> json) => Transportista(
    verificacion: EstadoVerificacion.from(json['verificacion'] as String),
    motivoRechazo: json['motivo_rechazo'] as String?,
    enServicio: json['en_servicio'] as bool,
    trabajosCompletados: json['trabajos_completados'] as int,
  );

  /// Before the carrier has created their row at all.
  static const sinCrear = Transportista(
    verificacion: EstadoVerificacion.sinIniciar,
    enServicio: false,
    trabajosCompletados: 0,
  );

  final EstadoVerificacion verificacion;
  final String? motivoRechazo;
  final bool enServicio;
  final int trabajosCompletados;
}

/// A carrier's vehicle (`mi_vehiculo()`), including `patente`.
class Vehiculo {
  const Vehiculo({
    required this.tipo,
    this.modelo,
    this.patente,
    this.volumenM3,
    this.cargaKg,
    required this.equipo,
    required this.fotos,
  });

  factory Vehiculo.fromJson(Map<String, dynamic> json) => Vehiculo(
    tipo: json['tipo'] as String,
    modelo: json['modelo'] as String?,
    patente: json['patente'] as String?,
    volumenM3: (json['volumen_m3'] as num?)?.toDouble(),
    cargaKg: json['carga_kg'] as int?,
    equipo: List<String>.from(json['equipo'] as List),
    fotos: List<String>.from(json['fotos'] as List),
  );

  final String tipo;
  final String? modelo;
  final String? patente;
  final double? volumenM3;
  final int? cargaKg;
  final List<String> equipo;
  final List<String> fotos;
}

/// One uploaded verification document.
class Documento {
  const Documento({
    required this.tipo,
    required this.archivoPath,
    required this.estado,
    this.motivoRechazo,
    this.venceEl,
  });

  factory Documento.fromJson(Map<String, dynamic> json) => Documento(
    tipo: TipoDocumento.values.firstWhere(
      (t) => t.dbValue == json['tipo'],
    ),
    archivoPath: json['archivo_path'] as String,
    estado: EstadoVerificacion.from(json['estado'] as String),
    motivoRechazo: json['motivo_rechazo'] as String?,
    venceEl: json['vence_el'] == null
        ? null
        : DateTime.parse(json['vence_el'] as String),
  );

  final TipoDocumento tipo;
  final String archivoPath;
  final EstadoVerificacion estado;
  final String? motivoRechazo;
  final DateTime? venceEl;
}
