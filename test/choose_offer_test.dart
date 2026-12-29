import 'dart:convert';
import 'dart:typed_data';

import 'package:fletesflex/routes.dart';
import 'package:fletesflex/services/solicitudes_service.dart';
import 'package:fletesflex/utils/photo_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _request({String status = 'publicada'}) => {
      'id': 'r1',
      'numero': 1001,
      'tipo': 'mudanza',
      'estado': status,
      'fecha': '2027-03-10',
      'franja': 'tarde',
      'origen_zona': 'Palermo',
      'destino_zona': 'Caballito',
      'precio': 75000,
    };

Map<String, dynamic> _offer(
  String id,
  String name, {
  String status = 'pendiente',
  bool complete = true,
}) =>
    {
      'id': id,
      'precio': 75000,
      'nota': complete ? 'Llevo mantas.' : null,
      'llegada': complete ? '09:30:00' : null,
      'estado': status,
      'creado_en': '2026-12-29T12:00:00Z',
      'transportistas': {
        'id': 'c-$id',
        'verificacion': 'aprobado',
        'trabajos_completados': complete ? 12 : 0,
        'creado_en': '2026-10-05T12:00:00Z',
        'perfiles': {
          'nombre': name,
          'foto_path': null,
          'promedio': complete ? 4.8 : null,
          'cantidad_calificaciones': complete ? 3 : 0,
        },
        'vehiculos': complete
            ? {
                'tipo': 'camion_chico',
                'modelo': 'Ford Transit',
                'volumen_m3': 14,
                'carga_kg': 1200,
                'equipo': ['sogas', 'algo_nuevo'],
                'fotos': <String>[],
              }
            : null,
      },
    };

void main() {
  late List<http.Request> requests;
  late Object Function(http.Request) answer;

  setUp(() {
    requests = [];
    SolicitudesService.testClient = SupabaseClient(
      'http://localhost',
      'key',
      authOptions: const AuthClientOptions(autoRefreshToken: false),
      httpClient: MockClient((request) async {
        requests.add(request);
        final result = answer(request);
        return http.Response(
          jsonEncode(result),
          result is Map && result.containsKey('message') ? 400 : 200,
          headers: {'content-type': 'application/json'},
          request: request,
        );
      }),
    );
  });
  tearDown(() => SolicitudesService.testClient = null);

  Future<void> open(WidgetTester tester, String route, [Object? id]) async {
    tester.view.physicalSize = const Size(700, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(initialRoute: AppRoutes.home, routes: AppRoutes.table),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed(route, arguments: id);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  testWidgets('from the list of requests to a chosen carrier', (tester) async {
    var chosen = false;
    answer = (request) {
      final path = request.url.path;
      if (path.endsWith('elegir_oferta')) {
        expect(jsonDecode(request.body), {'oferta_id': 'o1'});
        if (!chosen) {
          chosen = true;
          return {'code': 'P0001', 'message': 'oferta_no_disponible'};
        }
        return 'service-1';
      }
      if (path.endsWith('calificaciones')) {
        return [
          {
            'estrellas': 5,
            'comentario': 'Muy prolijo.',
            'creado_en': '2026-12-01T12:00:00Z',
            'autor': {'nombre': 'Ana', 'foto_path': null},
          },
        ];
      }
      final offers = [
        _offer('o1', 'Andrés'),
        _offer('o2', '', complete: false),
      ];
      if (path.endsWith('ofertas')) {
        return [
          {...offers.first, 'solicitudes': _request()},
        ];
      }
      return [
        {..._request(), 'ofertas': offers},
      ];
    };

    await open(tester, AppRoutes.misSolicitudes);
    // Only the user's own, even if they can read others as a carrier.
    expect(
      requests.last.url.queryParameters['solicitante_id'],
      'eq.${SolicitudesService.testUserId}',
    );
    expect(find.text('Palermo → Caballito'), findsOneWidget);
    await tap(tester, '2 ofertas');

    expect(find.text('Andrés'), findsOneWidget);
    expect(find.text('Llega 09:30 hs'), findsOneWidget);
    expect(find.text('Transportista'), findsOneWidget);
    expect(find.text('Sin calificaciones'), findsOneWidget);

    await tester.tap(find.text('Ver perfil completo').first);
    await tester.pumpAndSettle();
    expect(find.text('Camión chico'), findsOneWidget);
    expect(find.text('Capacidad: 14 m³ · hasta 1200 kg'), findsOneWidget);
    expect(find.text('En FletesFlex desde Octubre de 2026'), findsOneWidget);
    expect(find.text('algo_nuevo'), findsOneWidget);
    expect(find.text('Muy prolijo.'), findsOneWidget);

    await tap(tester, 'Elegir esta oferta');
    expect(find.text(r'$75.000'), findsOneWidget);
    await tap(tester, 'Confirmar y continuar');
    expect(find.text('Esta oferta ya no está disponible.'), findsOneWidget);
    await tap(tester, 'Confirmar y continuar');
    expect(find.text('¡Listo, confirmaste a Andrés!'), findsOneWidget);
    // The payment screens still show made-up bank data.
    expect(find.text('Ir a pagar'), findsNothing);
  });

  testWidgets('offers: empty, error and already chosen', (tester) async {
    Object offers = <Object>[];
    var status = 'publicada';
    answer = (_) => offers is List
        ? [
            {..._request(status: status), 'ofertas': offers},
          ]
        : offers;
    await open(tester, AppRoutes.listadoOfertas, 'r1');
    expect(find.textContaining('Todavía no hay ofertas'), findsOneWidget);

    offers = {'code': 'x', 'message': 'x'};
    await tap(tester, 'Actualizar');
    expect(find.text('Algo salió mal. Probá de nuevo.'), findsOneWidget);

    offers = [_offer('o1', 'Andrés', status: 'elegida')];
    status = 'asignada';
    await tap(tester, 'Reintentar');
    expect(find.text('Ya elegiste transportista.'), findsOneWidget);
    expect(find.text('Elegir'), findsNothing);
    expect(find.text('Cancelar solicitud'), findsNothing);
  });

  testWidgets('cancelling asks first', (tester) async {
    answer = (request) => request.url.path.contains('/rpc/')
        ? {}
        : [
            {..._request(), 'ofertas': <Object>[]},
          ];
    bool cancelled() =>
        requests.any((r) => r.url.path.endsWith('cancelar_solicitud'));
    await open(tester, AppRoutes.listadoOfertas, 'r1');
    await tap(tester, 'Cancelar solicitud');
    await tap(tester, 'Volver');
    expect(cancelled(), isFalse);
    await tap(tester, 'Cancelar solicitud');
    await tap(tester, 'Sí, cancelar');
    expect(cancelled(), isTrue);
    expect(find.text('¿Qué necesitás trasladar hoy?'), findsOneWidget);
  });

  testWidgets('without an id it returns home', (tester) async {
    answer = (_) => <Object>[];
    await open(tester, AppRoutes.confirmacionTransportista);
    expect(find.text('¿Qué necesitás trasladar hoy?'), findsOneWidget);
  });

  test('photos go to the folder of the request and are registered', () async {
    answer = (request) => request.url.path.contains('/storage/')
        ? {'Key': 'x', 'Id': 'x'}
        : {};
    final photo =
        PickedPhoto(bytes: Uint8List.fromList([1]), width: 1, height: 1);
    await SolicitudesService.savePhotos('r1', [photo, photo]);
    expect(
      requests.map((r) => r.url.path).take(2),
      everyElement(contains('/object/solicitudes/r1/')),
    );
    expect(jsonDecode(requests.last.body), {
      'solicitud_id': 'r1',
      'fotos': ['r1/1.jpg', 'r1/2.jpg'],
    });
  });
}
