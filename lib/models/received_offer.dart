import '../utils/format.dart';
import 'request_draft.dart';
import 'service_type.dart';

/// Turns a file path in a public bucket into its URL.
typedef PublicUrl = String Function(String bucket, String path);

/// A published request ("solicitud") as its owner sees it.
class PublishedRequest {
  const PublishedRequest({
    required this.id,
    required this.number,
    required this.type,
    required this.status,
    required this.originZone,
    required this.destinationZone,
    required this.price,
    this.date,
    this.slot,
    this.pendingOffers = 0,
  });

  factory PublishedRequest.fromJson(Map<String, dynamic> json) {
    final offers = json['ofertas'] as List? ?? const [];
    final date = json['fecha'] as String?;
    return PublishedRequest(
      id: json['id'] as String,
      number: json['numero'] as int,
      type: ServiceType.values.byName(json['tipo'] as String),
      status: RequestStatus.values.byName(json['estado'] as String),
      originZone: json['origen_zona'] as String,
      destinationZone: json['destino_zona'] as String,
      price: json['precio'] as int,
      date: date == null ? null : DateTime.parse(date),
      slot: TimeSlot.values.asNameMap()[json['franja']],
      pendingOffers: offers.where((o) => o['estado'] == 'pendiente').length,
    );
  }

  final String id;
  final int number;
  final ServiceType type;
  final RequestStatus status;
  final String originZone;
  final String destinationZone;

  /// Whole ARS.
  final int price;

  /// Null when it's wanted as soon as possible.
  final DateTime? date;
  final TimeSlot? slot;
  final int pendingOffers;

  String get route => '$originZone → $destinationZone';

  String get dateLabel =>
      date == null ? 'Lo antes posible' : formatDateShort(date!);

  String get schedule =>
      slot == null ? dateLabel : '$dateLabel · ${slot!.label}';
}

enum RequestStatus { publicada, asignada, cancelada, vencida }

/// Public data of a carrier.
class CarrierProfile {
  const CarrierProfile({
    required this.id,
    required this.name,
    required this.verified,
    required this.completedJobs,
    required this.since,
    this.photoUrl,
    this.rating,
    this.reviewCount = 0,
    this.vehicle,
  });

  factory CarrierProfile.fromJson(
    Map<String, dynamic> json,
    PublicUrl publicUrl,
  ) {
    final profile = json['perfiles'] as Map<String, dynamic>;
    final name = (profile['nombre'] as String).trim();
    final photo = profile['foto_path'] as String?;
    final vehicle = json['vehiculos'] as Map<String, dynamic>?;
    return CarrierProfile(
      id: json['id'] as String,
      name: name.isEmpty ? 'Transportista' : name,
      verified: json['verificacion'] == 'aprobado',
      completedJobs: json['trabajos_completados'] as int,
      since: DateTime.parse(json['creado_en'] as String).toLocal(),
      photoUrl: photo == null ? null : publicUrl('fotos-perfil', photo),
      rating: (profile['promedio'] as num?)?.toDouble(),
      reviewCount: profile['cantidad_calificaciones'] as int,
      vehicle: vehicle == null ? null : Vehicle.fromJson(vehicle, publicUrl),
    );
  }

  final String id;
  final String name;
  final bool verified;
  final int completedJobs;
  final DateTime since;
  final String? photoUrl;

  /// Null until someone rates them.
  final double? rating;
  final int reviewCount;
  final Vehicle? vehicle;

  String get jobsLabel =>
      completedJobs == 1 ? '1 viaje' : '$completedJobs viajes';
}

class Vehicle {
  const Vehicle({
    required this.type,
    this.model,
    this.volumeM3,
    this.loadKg,
    this.equipment = const [],
    this.photoUrl,
  });

  factory Vehicle.fromJson(Map<String, dynamic> json, PublicUrl publicUrl) {
    final photos = json['fotos'] as List;
    return Vehicle(
      type: json['tipo'] as String,
      model: json['modelo'] as String?,
      volumeM3: json['volumen_m3'] as num?,
      loadKg: json['carga_kg'] as int?,
      equipment: (json['equipo'] as List).cast<String>(),
      photoUrl: photos.isEmpty
          ? null
          : publicUrl('vehiculos', photos.first as String),
    );
  }

  /// Codes agreed in docs/BASE_DE_DATOS.md.
  static const _typeLabels = {
    'camioneta': 'Camioneta',
    'camion_chico': 'Camión chico',
    'camion_grande': 'Camión grande',
    'utilitario': 'Utilitario',
  };

  final String type;
  final String? model;
  final num? volumeM3;
  final int? loadKg;
  final List<String> equipment;
  final String? photoUrl;

  String get typeLabel => _typeLabels[type] ?? type;

  String get title => (model ?? '').isEmpty ? typeLabel : model!;

  /// "14 m³ · hasta 1200 kg", or null when unknown.
  String? get capacity {
    final parts = [
      if (volumeM3 != null) '$volumeM3 m³',
      if (loadKg != null) 'hasta $loadKg kg',
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}

/// A carrier's offer on one of the user's requests.
class ReceivedOffer {
  const ReceivedOffer({
    required this.id,
    required this.price,
    required this.carrier,
    this.note = '',
    this.arrival,
    this.chosen = false,
  });

  factory ReceivedOffer.fromJson(
    Map<String, dynamic> json,
    PublicUrl publicUrl,
  ) =>
      ReceivedOffer(
        id: json['id'] as String,
        price: json['precio'] as int,
        note: json['nota'] as String? ?? '',
        arrival: (json['llegada'] as String?)?.substring(0, 5),
        chosen: json['estado'] == 'elegida',
        carrier: CarrierProfile.fromJson(
          json['transportistas'] as Map<String, dynamic>,
          publicUrl,
        ),
      );

  final String id;

  /// Whole ARS.
  final int price;
  final String note;

  /// "09:30".
  final String? arrival;
  final bool chosen;
  final CarrierProfile carrier;
}

/// What someone wrote about a carrier.
class CarrierReview {
  const CarrierReview({
    required this.author,
    required this.stars,
    required this.text,
    required this.date,
    this.photoUrl,
  });

  factory CarrierReview.fromJson(
    Map<String, dynamic> json,
    PublicUrl publicUrl,
  ) {
    final author = json['autor'] as Map<String, dynamic>;
    final name = (author['nombre'] as String).trim();
    final photo = author['foto_path'] as String?;
    return CarrierReview(
      author: name.isEmpty ? 'Usuario' : name,
      photoUrl: photo == null ? null : publicUrl('fotos-perfil', photo),
      stars: json['estrellas'] as int,
      text: json['comentario'] as String? ?? '',
      date: DateTime.parse(json['creado_en'] as String).toLocal(),
    );
  }

  final String author;
  final String? photoUrl;
  final int stars;
  final String text;
  final DateTime date;
}
