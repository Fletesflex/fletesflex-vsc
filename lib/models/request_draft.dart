import '../utils/format.dart';
import '../utils/photo_picker.dart';
import 'service_type.dart';

/// Time window for the service. The names are the values stored in the
/// database (`solicitudes.franja`).
enum TimeSlot {
  manana('Mañana (09-13 hs)'),
  tarde('Tarde (13-18 hs)'),
  noche('Noche (18-21 hs)');

  const TimeSlot(this.label);
  final String label;
}

/// Extra services that change the price. The names are the values stored in
/// the database (`solicitudes.necesidades`).
enum RequestExtra {
  ayudantes('Necesita ayudantes'),
  sogas('Elevación con sogas'),
  escalera('Subida por escalera');

  const RequestExtra(this.label);
  final String label;
}

/// Kind of property at an address.
enum PropertyType {
  casa('Casa'),
  departamento('Departamento');

  const PropertyType(this.label);
  final String label;
}

/// One end of the trip. Carriers only see [zone] until they are chosen;
/// [street] and [detail] are stored apart.
class RequestAddress {
  const RequestAddress({
    required this.zone,
    required this.street,
    this.detail = '',
  });

  final String zone;
  final String street;

  /// Property type, floor or a reference ("Departamento, piso 4, depto B").
  final String detail;

  /// Message for the user, or null when the address is complete. [name] is
  /// how the form calls it ("origen", "retiro").
  String? problem(String name) {
    if (street.length < 5) return 'Completá la dirección de $name.';
    if (zone.isEmpty) return 'Completá el barrio o localidad de $name.';
    if (street.length > 200 || zone.length > 60 || detail.length > 200) {
      return 'Los datos de $name son demasiado largos.';
    }
    return null;
  }

  String get summary =>
      '$zone: $street${detail.isEmpty ? '' : ', $detail'}';
}

enum CargoSize {
  chico('Chico'),
  mediano('Mediano'),
  grande('Grande');

  const CargoSize(this.label);
  final String label;
}

/// An object the user wants moved.
class CargoItem {
  const CargoItem({
    required this.name,
    required this.size,
    this.quantity = 1,
  });

  static const maxNameLength = 80;
  static const maxQuantity = 99;

  /// Most objects accepted per request.
  static const maxItems = 50;

  final String name;
  final CargoSize size;
  final int quantity;

  String get summary =>
      '${quantity > 1 ? '$quantity x ' : ''}$name (${size.label})';

  Map<String, dynamic> toJson() => {
        'nombre': name,
        'tamano': size.name,
        'cantidad': quantity,
      };
}

/// What is sent on a "Mensajería" request.
enum PackageType {
  documentos('Documentos / sobre'),
  cajaChica('Caja chica'),
  bolsaMochila('Bolsa / mochila'),
  otro('Otro');

  const PackageType(this.label);
  final String label;
}

class PackageDetails {
  const PackageDetails({
    required this.type,
    required this.weightKg,
    this.instructions = '',
  });

  static const maxInstructionsLength = 300;

  final PackageType type;
  final int weightKg;
  final String instructions;

  Map<String, dynamic> toJson() => {
        'paquete': type.name,
        'peso_kg': weightKg,
        if (instructions.isNotEmpty) 'instrucciones': instructions,
      };
}

/// A request being filled in. It travels through the form steps as the route
/// argument, because it has no id until it's published.
class RequestDraft {
  const RequestDraft({
    required this.type,
    required this.origin,
    required this.destination,
    this.date,
    this.slot,
    this.items = const [],
    this.extras = const {},
    this.package,
    this.photos = const [],
  });

  final ServiceType type;
  final RequestAddress origin;
  final RequestAddress destination;

  /// Null, like [slot], when it's wanted as soon as possible.
  final DateTime? date;
  final TimeSlot? slot;
  final List<CargoItem> items;
  final Set<RequestExtra> extras;

  /// Only for [ServiceType.mensajeria].
  final PackageDetails? package;

  /// Uploaded after publishing: their folder is the request's id.
  final List<PickedPhoto> photos;

  bool get asSoonAsPossible => date == null;

  List<String> get extraCodes => [for (final extra in extras) extra.name];

  String get scheduleLabel => date == null
      ? 'Lo antes posible'
      : '${formatDateLong(date!)} — ${slot!.label}';

  RequestDraft copyWith({
    DateTime? date,
    TimeSlot? slot,
    List<CargoItem>? items,
    Set<RequestExtra>? extras,
    PackageDetails? package,
    List<PickedPhoto>? photos,
  }) =>
      RequestDraft(
        type: type,
        origin: origin,
        destination: destination,
        date: date ?? this.date,
        slot: slot ?? this.slot,
        items: items ?? this.items,
        extras: extras ?? this.extras,
        package: package ?? this.package,
        photos: photos ?? this.photos,
      );

  /// Payload of `publicar_solicitud`. [price] is the one shown to the user:
  /// the database rejects the request if it isn't the current one.
  Map<String, dynamic> toJson({required int price}) => {
        'tipo': type.name,
        'lo_antes_posible': asSoonAsPossible,
        'fecha': date == null ? null : _isoDate(date!),
        'franja': slot?.name,
        'origen_zona': origin.zone,
        'origen': origin.street,
        'origen_detalle': origin.detail,
        'destino_zona': destination.zone,
        'destino': destination.street,
        'destino_detalle': destination.detail,
        'necesidades': extraCodes,
        'detalle': package?.toJson() ??
            {
              'objetos': [for (final item in items) item.toJson()],
            },
        'precio_visto': price,
      };

  /// Calendar day without time zone conversion.
  static String _isoDate(DateTime d) => '${d.year}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
