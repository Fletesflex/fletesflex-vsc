import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/request_draft.dart';
import '../models/service_type.dart';
import '../utils/photo_picker.dart';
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

  /// Signed-in user while [testClient] is set.
  static const testUserId = 'test-user';

  /// Shared by the services of the requester side.
  static SupabaseClient get client {
    if (testClient != null) return testClient!;
    if (AuthService.isDemo) {
      throw const RequestFailure(
        'Modo demo: falta configurar Supabase para publicar.',
      );
    }
    return Supabase.instance.client;
  }

  static String get userId {
    if (testClient != null) return testUserId;
    final id = client.auth.currentUser?.id;
    if (id == null) {
      throw const RequestFailure('Tu sesión venció. Volvé a ingresar.');
    }
    return id;
  }

  /// Price in whole ARS for a service with these [extras].
  static Future<int> quote(ServiceType type, List<String> extras) => guard(
        () async => await client.rpc<int>(
          'cotizar_solicitud',
          params: {'tipo': type.name, 'necesidades': extras},
        ),
      );

  /// Publishes [draft] at the [price] the user accepted. Returns its id.
  static Future<String> publish(RequestDraft draft, {required int price}) =>
      guard(
        () async => await client.rpc<String>(
          'publicar_solicitud',
          params: {'datos': draft.toJson(price: price)},
        ),
      );

  /// Uploads the [photos] of a request that was just published.
  static Future<void> savePhotos(String id, List<PickedPhoto> photos) =>
      guard(() async {
        final bucket = client.storage.from('solicitudes');
        final paths = [for (var i = 1; i <= photos.length; i++) '$id/$i.jpg'];
        await Future.wait([
          for (final (i, photo) in photos.indexed)
            bucket.uploadBinary(
              paths[i],
              photo.bytes,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            ),
        ]);
        await client.rpc<void>(
          'guardar_fotos_solicitud',
          params: {'solicitud_id': id, 'fotos': paths},
        );
      });

  /// Cancels a request that nobody was chosen for yet.
  static Future<void> cancel(String id) => guard(
        () async => await client.rpc<void>(
          'cancelar_solicitud',
          params: {'solicitud_id': id},
        ),
      );

  /// Runs [action], turning any error into a [RequestFailure].
  static Future<T> guard<T>(Future<T> Function() action) async {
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
    if (error is StorageException) {
      return const RequestFailure('No pudimos subir las fotos.');
    }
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
      'solicitud_no_disponible' => const RequestFailure(
          'Esta solicitud ya tiene transportista o fue cancelada.',
        ),
      'solicitud_vencida' => const RequestFailure(
          'La fecha de esta solicitud ya pasó. Publicá una nueva.',
        ),
      'oferta_no_disponible' =>
        const RequestFailure('Esta oferta ya no está disponible.'),
      'sin_sesion' =>
        const RequestFailure('Tu sesión venció. Volvé a ingresar.'),
      _ => const RequestFailure('Algo salió mal. Probá de nuevo.'),
    };
  }
}
