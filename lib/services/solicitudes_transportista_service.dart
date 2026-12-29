import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/request.dart';
import 'auth_service.dart';

/// Error whose [message] can be shown to the user as is.
class VerSolicitudesFailure implements Exception {
  const VerSolicitudesFailure(this.message);

  final String message;
}

/// Published requests ("solicitudes"), as the signed-in carrier can see
/// them: RLS only returns `publicada` ones once they're approved
/// (`transportistas.verificacion = 'aprobado'`).
abstract final class SolicitudesTransportistaService {
  @visibleForTesting
  static SupabaseClient? testClient;

  static const testUserId = 'test-user';

  static SupabaseClient get client {
    if (testClient != null) return testClient!;
    if (AuthService.isDemo) {
      throw const VerSolicitudesFailure(
        'Modo demo: falta configurar Supabase para ver solicitudes.',
      );
    }
    return Supabase.instance.client;
  }

  /// Published requests, newest first.
  static Future<List<TransportRequest>> disponibles() => guard(() async {
    final rows = await client
        .from('solicitudes')
        .select()
        .eq('estado', 'publicada')
        .order('creado_en', ascending: false);
    return [for (final row in rows) TransportRequest.fromJson(row)];
  });

  /// A single request, or null if it doesn't exist or isn't visible to us.
  static Future<TransportRequest?> obtener(String id) => guard(() async {
    final row = await client
        .from('solicitudes')
        .select()
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : TransportRequest.fromJson(row);
  });

  /// Signed URLs (5 min) for [paths] in the private `solicitudes` bucket.
  static Future<List<String>> fotoUrls(List<String> paths) => guard(() async {
    if (paths.isEmpty) return [];
    final results = await client.storage
        .from('solicitudes')
        .createSignedUrlsResult(paths, 300);
    return [
      for (final result in results)
        if (result is SignedUrlSuccess) result.signedUrl,
    ];
  });

  /// Runs [action], turning any error into a [VerSolicitudesFailure].
  static Future<T> guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on VerSolicitudesFailure {
      rethrow;
    } on Exception catch (error) {
      debugPrint('Solicitudes (transportista) error: $error');
      throw failureFor(error);
    }
  }

  static VerSolicitudesFailure failureFor(Object error) {
    if (error is StorageException) {
      return const VerSolicitudesFailure('No pudimos cargar las fotos.');
    }
    if (error is! PostgrestException) {
      return const VerSolicitudesFailure(
        'No pudimos conectarnos. Revisá tu conexión y probá de nuevo.',
      );
    }
    return const VerSolicitudesFailure('Algo salió mal. Probá de nuevo.');
  }
}
