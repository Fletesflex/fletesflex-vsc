import 'request_draft.dart';
import 'service_type.dart';

/// A published request ("solicitud"), as a carrier sees it: the exact
/// address isn't included — only the zone, until they're the one chosen.
class TransportRequest {
  const TransportRequest({
    required this.id,
    required this.numero,
    required this.type,
    required this.origenZona,
    required this.destinoZona,
    this.fecha,
    this.franja,
    required this.loAntesPosible,
    required this.precio,
    required this.necesidades,
    required this.detalle,
    required this.fotos,
    required this.creadoEn,
  });

  factory TransportRequest.fromJson(Map<String, dynamic> json) =>
      TransportRequest(
        id: json['id'] as String,
        numero: json['numero'] as int,
        type: ServiceType.values.byName(json['tipo'] as String),
        origenZona: json['origen_zona'] as String,
        destinoZona: json['destino_zona'] as String,
        fecha: json['fecha'] == null
            ? null
            : DateTime.parse(json['fecha'] as String),
        franja: json['franja'] == null
            ? null
            : TimeSlot.values.byName(json['franja'] as String),
        loAntesPosible: json['lo_antes_posible'] as bool,
        precio: json['precio'] as int,
        necesidades: List<String>.from(json['necesidades'] as List),
        detalle: json['detalle'] as Map<String, dynamic>,
        fotos: List<String>.from(json['fotos'] as List),
        creadoEn: DateTime.parse(json['creado_en'] as String),
      );

  final String id;
  final int numero;
  final ServiceType type;

  /// Zone only: the exact address is in `solicitud_direcciones`, hidden
  /// until a carrier is chosen.
  final String origenZona;
  final String destinoZona;

  final DateTime? fecha;
  final TimeSlot? franja;
  final bool loAntesPosible;
  final int precio;

  /// Codes: `ayudantes`, `sogas`, `escalera`.
  final List<String> necesidades;

  /// `{objetos: [...]}` for mudanza/flete, `{paquete, peso_kg, ...}` for
  /// mensajería — see docs/BASE_DE_DATOS.md.
  final Map<String, dynamic> detalle;

  /// Paths in the private `solicitudes` bucket; sign them to display.
  final List<String> fotos;

  final DateTime creadoEn;

  String get route => '$origenZona → $destinoZona';

  String get schedule =>
      loAntesPosible ? 'Lo antes posible' : '${_shortDate(fecha!)} · ${franja!.shortLabel}';

  /// (icon asset, label) pairs for the requirement tags.
  List<(String, String)> get requirements => [
    for (final codigo in necesidades) ?_requirementLabels[codigo],
  ];

  static const _requirementLabels = {
    'ayudantes': ('assets/icons/users_muted.svg', 'Ayudantes'),
    'escalera': ('assets/icons/trending_up_muted.svg', 'Escalera'),
    'sogas': ('assets/icons/anchor_muted.svg', 'Sogas'),
  };

  static String _shortDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
}

extension on TimeSlot {
  String get shortLabel => switch (this) {
    TimeSlot.manana => 'Mañana',
    TimeSlot.tarde => 'Tarde',
    TimeSlot.noche => 'Noche',
  };
}
