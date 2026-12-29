import 'service_type.dart';

/// State of an offer the carrier sent ("oferta"), as stored in the database.
enum OfferStatus {
  pendiente,
  elegida,
  rechazada,
  retirada;

  static OfferStatus parse(String value) => OfferStatus.values.byName(value);
}

/// An offer made by the signed-in carrier, with just what's needed to show
/// it in "Mis ofertas" and the confirmation screen.
class MyOffer {
  const MyOffer({
    required this.id,
    required this.solicitudId,
    required this.numero,
    required this.type,
    required this.origenZona,
    required this.destinoZona,
    this.fecha,
    required this.loAntesPosible,
    required this.precio,
    required this.estado,
    required this.servicioFinalizado,
    required this.creadoEn,
  });

  factory MyOffer.fromJson(Map<String, dynamic> json) {
    final solicitud = json['solicitudes'] as Map<String, dynamic>;
    // "servicios" is embedded through a unique foreign key: Postgrest treats
    // it as a to-one relation (an object or null), not a list.
    final servicio = json['servicios'] as Map<String, dynamic>?;
    return MyOffer(
      id: json['id'] as String,
      solicitudId: json['solicitud_id'] as String,
      numero: solicitud['numero'] as int,
      type: ServiceType.values.byName(solicitud['tipo'] as String),
      origenZona: solicitud['origen_zona'] as String,
      destinoZona: solicitud['destino_zona'] as String,
      fecha: solicitud['fecha'] == null
          ? null
          : DateTime.parse(solicitud['fecha'] as String),
      loAntesPosible: solicitud['lo_antes_posible'] as bool,
      precio: json['precio'] as int,
      estado: OfferStatus.parse(json['estado'] as String),
      servicioFinalizado: servicio?['estado'] == 'finalizado',
      creadoEn: DateTime.parse(json['creado_en'] as String),
    );
  }

  final String id;
  final String solicitudId;
  final int numero;
  final ServiceType type;
  final String origenZona;
  final String destinoZona;
  final DateTime? fecha;
  final bool loAntesPosible;
  final int precio;
  final OfferStatus estado;
  final bool servicioFinalizado;
  final DateTime creadoEn;

  String get route => '$origenZona → $destinoZona';

  String get schedule => loAntesPosible || fecha == null
      ? 'Lo antes posible'
      : '${fecha!.day.toString().padLeft(2, '0')}/'
          '${fecha!.month.toString().padLeft(2, '0')}/${fecha!.year}';
}
