import 'dart:convert';
import 'dart:io';

import 'package:fletesflex/models/request_draft.dart';
import 'package:fletesflex/models/service_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const origin = RequestAddress(
    zone: 'Palermo',
    street: 'Av. Santa Fe 2345',
    detail: 'Departamento, piso 4, depto B',
  );
  const destination = RequestAddress(
    zone: 'Caballito',
    street: 'Av. Rivadavia 5420',
    detail: 'Casa',
  );

  // The database tests publish this same file.
  test('a draft is sent the way the database expects it', () {
    final draft = RequestDraft(
      type: ServiceType.mudanza,
      origin: origin,
      destination: destination,
      date: DateTime(2027, 3, 10),
      slot: TimeSlot.tarde,
      items: const [CargoItem(name: 'Heladera', size: CargoSize.grande)],
      extras: const {RequestExtra.ayudantes, RequestExtra.escalera},
    );
    final example = jsonDecode(
      File('supabase/pruebas/solicitud_ejemplo.json').readAsStringSync(),
    );
    expect(jsonDecode(jsonEncode(draft.toJson(price: 75000))), example);
  });

  test('incomplete addresses are explained', () {
    expect(origin.problem('origen'), isNull);
    expect(
      const RequestAddress(zone: 'Palermo', street: '').problem('origen'),
      contains('dirección de origen'),
    );
    expect(
      const RequestAddress(zone: '', street: 'Av. Santa Fe 1').problem('x'),
      contains('barrio'),
    );
  });
}
