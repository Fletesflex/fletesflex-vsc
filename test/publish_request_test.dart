import 'dart:convert';

import 'package:fletesflex/routes.dart';
import 'package:fletesflex/services/solicitudes_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fake server: answers each function with [responses] in order, and keeps
/// what the app sent.
class _Server {
  final published = <Map<String, dynamic>>[];
  final quotes = <Object>[];
  final publishResults = <Object>[];

  late final client = SupabaseClient(
    'http://localhost',
    'key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
    httpClient: MockClient((request) async {
      final isQuote = request.url.path.endsWith('cotizar_solicitud');
      if (!isQuote) {
        published.add((jsonDecode(request.body) as Map)['datos']);
      }
      final result = (isQuote ? quotes : publishResults).removeAt(0);
      final failed = result is Map;
      return http.Response(
        jsonEncode(result),
        failed ? 400 : 200,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }),
  );
}

Map<String, String> _error(String message) =>
    {'code': 'P0001', 'message': message};

void main() {
  late _Server server;

  setUp(() {
    server = _Server();
    SolicitudesService.testClient = server.client;
  });
  tearDown(() => SolicitudesService.testClient = null);

  Future<void> open(WidgetTester tester, String route) async {
    // Wide because the test font is wider than the real one.
    tester.view.physicalSize = const Size(700, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(initialRoute: AppRoutes.home, routes: AppRoutes.table),
    );
    tester.state<NavigatorState>(find.byType(Navigator)).pushNamed(route);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, List<String> values) async {
    for (final (i, value) in values.indexed) {
      await tester.enterText(find.byType(TextField).at(i), value);
    }
    await tester.pump();
  }

  Future<void> addObject(WidgetTester tester, String name) async {
    await tap(tester, 'Agregar objeto');
    await tester.enterText(find.byType(TextField).last, name);
    await tap(tester, 'Agregar');
  }

  testWidgets('mudanza: validates, shows the server price and publishes it',
      (tester) async {
    await open(tester, AppRoutes.formularioPaso1);
    await tap(tester, 'Siguiente');
    expect(find.textContaining('Completá la dirección'), findsOneWidget);

    await fill(tester, ['Av. Santa Fe 2345', 'Palermo', 'Rivadavia 5420', 'Caballito']);
    await tester.tap(find.text('Casa').at(0));
    await tester.tap(find.text('Casa').at(1));
    await tap(tester, 'Siguiente');
    expect(find.text('Paso 2: Inventario'), findsOneWidget);

    await tap(tester, 'Ver resumen');
    expect(find.text('Agregá al menos un objeto.'), findsOneWidget);
    await addObject(tester, 'Heladera');

    // First attempt fails; "Reintentar" loads the price.
    server.quotes.addAll([_error('x'), 45000, 50000]);
    await tap(tester, 'Ver resumen');
    expect(find.textContaining('Palermo: Av. Santa Fe 2345'), findsOneWidget);
    await tap(tester, 'Confirmar y publicar');
    expect(server.published, isEmpty);
    await tap(tester, 'Reintentar');
    expect(find.text(r'$45.000'), findsOneWidget);

    // The price changed meanwhile: it's shown again before publishing.
    server.publishResults.addAll([_error('precio_cambio'), 'id-1']);
    await tap(tester, 'Confirmar y publicar');
    expect(find.text(r'$50.000'), findsOneWidget);
    await tap(tester, 'Confirmar y publicar');
    expect(find.text('¡Solicitud publicada!'), findsOneWidget);
    expect(server.published.map((p) => p['precio_visto']), [45000, 50000]);
    expect(server.published.last['detalle'], {
      'objetos': [
        {'nombre': 'Heladera', 'tamano': 'mediano', 'cantidad': 1},
      ],
    });
  });

  testWidgets('flete: publishes with date and time', (tester) async {
    await open(tester, AppRoutes.fletePaso1);
    await fill(tester, ['Av. Santa Fe 2345', 'Palermo', '4 B', 'Rivadavia 5420', 'Caballito']);
    for (var i = 0; i < 2; i++) {
      await tap(tester, 'Casa / Depto');
      await tap(tester, 'Casa');
    }
    await tap(tester, 'Siguiente');
    expect(find.text('Elegí la fecha y el horario.'), findsOneWidget);
    await tap(tester, 'Elegí la fecha');
    await tap(tester, 'OK');
    await tap(tester, 'Elegí el horario');
    await tap(tester, 'Tarde (13-18 hs)');
    await tap(tester, 'Siguiente');
    await addObject(tester, 'Sillón');
    server.quotes.add(30000);
    await tap(tester, 'Siguiente');
    expect(find.text(r'$30.000'), findsOneWidget);
    server.publishResults.add('id-2');
    await tap(tester, 'Confirmar y publicar flete');
    expect(find.text('¡Flete publicado!'), findsOneWidget);
    expect(server.published.single['franja'], 'tarde');
    expect(server.published.single['origen_detalle'], 'Casa, 4 B');
    await tap(tester, 'Volver al inicio');
    expect(find.text('¿Qué necesitás trasladar hoy?'), findsOneWidget);
  });

  testWidgets('mensajería: as soon as possible has no date', (tester) async {
    await open(tester, AppRoutes.mensajeriaPaso1);
    await fill(tester, ['Av. Santa Fe 2345', 'Palermo', '', 'Rivadavia 5420', 'Caballito']);
    await tap(tester, 'Programar');
    await tap(tester, 'Siguiente');
    expect(find.text('Elegí la fecha y el horario.'), findsOneWidget);
    await tap(tester, 'Lo antes posible');
    await tap(tester, 'Siguiente');
    server.quotes.add(12000);
    await tap(tester, 'Siguiente');
    server.publishResults.add('id-3');
    await tap(tester, 'Confirmar y publicar envío');
    expect(find.text('¡Envío publicado!'), findsOneWidget);
    final sent = server.published.single;
    expect(sent['lo_antes_posible'], isTrue);
    expect(sent['fecha'], isNull);
    expect(sent['detalle'], {'paquete': 'cajaChica', 'peso_kg': 5});
  });

  testWidgets('a step opened without its data returns home', (tester) async {
    await open(tester, AppRoutes.resumenPrecio);
    expect(find.text('¿Qué necesitás trasladar hoy?'), findsOneWidget);
  });
}
