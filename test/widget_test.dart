import 'package:fletesflex/main.dart';
import 'package:fletesflex/routes.dart';
import 'package:fletesflex/screens/login_screen.dart';
import 'package:fletesflex/services/auth_service.dart';
import 'package:fletesflex/utils/email.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

User _user(Map<String, dynamic> metadata) => User(
      id: 'u1',
      appMetadata: const {},
      userMetadata: metadata,
      aud: 'authenticated',
      createdAt: '2026-01-01T00:00:00Z',
    );

void main() {
  test('normalizeEmail cleans valid addresses and rejects the rest', () {
    expect(normalizeEmail(' Ana.Paz@Ejemplo.com '), 'ana.paz@ejemplo.com');
    for (final input in ['', 'ana', 'ana@', 'ana@ejemplo', 'a b@c.com']) {
      expect(normalizeEmail(input), isNull, reason: input);
    }
  });

  test('routeFor sends each account to its first screen', () {
    expect(AuthService.routeFor(_user({})), AppRoutes.elegirRol);
    expect(
      AuthService.routeFor(_user({'role': 'solicitante'})),
      AppRoutes.home,
    );
    expect(
      AuthService.routeFor(_user({'role': 'transportista'})),
      AppRoutes.transportistaSolicitudes,
    );
  });

  testWidgets('app starts and leaves the splash', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MyApp());
    expect(find.text('FletesFlex'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('login: bad email stays, good one asks for the code',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: const LoginScreen(), routes: {
        AppRoutes.codigoVerificacion:
            AppRoutes.table[AppRoutes.codigoVerificacion]!,
      }),
    );
    final button = find.text('Continuar');
    await tester.ensureVisible(button);

    await tester.enterText(find.byType(TextField), 'ana@');
    await tester.tap(button);
    await tester.pump();
    expect(find.textContaining('Revisá el email'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ana@ejemplo.com');
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Ingresá el código'), findsOneWidget);

    // A pasted code fills every box and enables "Verificar".
    await tester.enterText(find.byType(TextField).first, '123456');
    await tester.pump();
    final boxes = tester.widgetList<TextField>(find.byType(TextField));
    expect(boxes.map((box) => box.controller!.text).join(), '123456');
    final verify = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Verificar'),
    );
    expect(verify.onPressed, isNotNull);
  });
}
