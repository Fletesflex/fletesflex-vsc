import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/request_draft.dart';
import '../models/service_type.dart';
import 'auth_service.dart';

/// Error whose [message] can be shown to the user as is.
class RequestFailure implements Exception {
  const RequestFailure(this.message, {this.priceChanged = false});

  final String message;

  /// The price shown is no longer the current one: load it again.
  final bool priceChanged;
}

/// Requests ("solicitudes") made by the signed-in user. Prices and state
/// changes are decided by database functions, never here.
abstract final class SolicitudesService {
  @visibleForTesting
  static SupabaseClient? testClient;

  static SupabaseClient get _client {
    if (testClient != null) return testClient!;
    if (AuthService.isDemo) {
      throw const RequestFailure(
        'Modo demo: falta configurar Supabase para publicar.',
      );
    }
    return Supabase.instance.client;
  }

  /// Price in whole ARS for a service with these [extras].
  static Future<int> quote(ServiceType type, List<String> extras) => _guard(
        () async => await _client.rpc<int>(
          'cotizar_solicitud',
          params: {'tipo': type.name, 'necesidades': extras},
        ),
      );

  /// Publishes [draft] at the [price] the user accepted. Returns its id.
  static Future<String> publish(RequestDraft draft, {required int price}) =>
      _guard(
        () async => await _client.rpc<String>(
          'publicar_solicitud',
          params: {'datos': draft.toJson(price: price)},
        ),
      );

  /// Cancels a request that nobody was chosen for yet.
  static Future<void> cancel(String id) => _guard(
        () async => await _client.rpc<void>(
          'cancelar_solicitud',
          params: {'solicitud_id': id},
        ),
      );

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on RequestFailure {
      rethrow;
    } on Exception catch (error) {
      debugPrint('Request error: $error');
      throw failureFor(error);
    }
  }

  static RequestFailure failureFor(Object error) {
    if (error is! PostgrestException) {
      return const RequestFailure(
        'No pudimos conectarnos. Revisá tu conexión y probá de nuevo.',
      );
    }
    return switch (error.message) {
      'precio_cambio' => const RequestFailure(
          'El precio se actualizó. Revisalo y volvé a confirmar.',
          priceChanged: true,
        ),
      'fecha_invalida' =>
        const RequestFailure('Elegí una fecha desde hoy hasta un año.'),
      'datos_invalidos' =>
        const RequestFailure('Hay datos incompletos. Revisalos.'),
      'demasiadas_solicitudes' => const RequestFailure(
          'Ya tenés 10 solicitudes publicadas. Cancelá alguna para seguir.',
        ),
      'no_se_puede_cancelar' =>
        const RequestFailure('Esta solicitud ya no se puede cancelar.'),
      'sin_sesion' =>
        const RequestFailure('Tu sesión venció. Volvé a ingresar.'),
      _ => const RequestFailure('Algo salió mal. Probá de nuevo.'),
    };
  }
}
