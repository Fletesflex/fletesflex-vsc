import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/verificacion.dart';
import '../utils/photo_picker.dart';
import 'auth_service.dart';

/// Error whose [message] can be shown to the user as is.
class VerificacionFailure implements Exception {
  const VerificacionFailure(this.message);

  final String message;
}

/// Verification data and vehicle/documents of the signed-in carrier.
/// Approving a document is done from the Supabase panel, never from here.
abstract final class VerificacionService {
  @visibleForTesting
  static SupabaseClient? testClient;

  /// Signed-in user while [testClient] is set.
  static const testUserId = 'test-user';

  static SupabaseClient get client {
    if (testClient != null) return testClient!;
    if (AuthService.isDemo) {
      throw const VerificacionFailure(
        'Modo demo: falta configurar Supabase para verificar.',
      );
    }
    return Supabase.instance.client;
  }

  static String get userId {
    if (testClient != null) return testUserId;
    final id = client.auth.currentUser?.id;
    if (id == null) {
      throw const VerificacionFailure('Tu sesión venció. Volvé a ingresar.');
    }
    return id;
  }

  /// Crea la fila de transportista la primera vez que hace falta.
  static Future<void> ensureTransportista() => guard(
        () async => client.from('transportistas').upsert(
          {'id': userId, 'en_servicio': false},
          onConflict: 'id',
          ignoreDuplicates: true,
        ),
      );

  static Future<Transportista> myTransportista() => guard(() async {
        final rows = await client.rpc<List<dynamic>>('mi_transportista');
        if (rows.isEmpty) return Transportista.sinCrear;
        return Transportista.fromJson(rows.first as Map<String, dynamic>);
      });

  static Future<Vehiculo?> myVehiculo() => guard(() async {
        final rows = await client.rpc<List<dynamic>>('mi_vehiculo');
        if (rows.isEmpty) return null;
        return Vehiculo.fromJson(rows.first as Map<String, dynamic>);
      });

  static Future<List<Documento>> myDocumentos() => guard(() async {
        final rows = await client.from('documentos').select();
        return [for (final row in rows) Documento.fromJson(row)];
      });

  /// Sube [foto] como documento [tipo]. Los documentos no se pisan: se sube
  /// un archivo nuevo y el trigger de la base lo vuelve a poner en revisión.
  static Future<void> uploadDocumento(
    TipoDocumento tipo,
    PickedPhoto foto, {
    DateTime? venceEl,
  }) => guard(() async {
        final path =
            '$userId/${tipo.dbValue}_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await client.storage.from('documentos').uploadBinary(
              path,
              foto.bytes,
              fileOptions: const FileOptions(contentType: 'image/jpeg'),
            );
        final venceElStr = venceEl?.toIso8601String().substring(0, 10);
        try {
          await client.from('documentos').insert({
            'transportista_id': userId,
            'tipo': tipo.dbValue,
            'archivo_path': path,
            'vence_el': venceElStr,
          });
        } on PostgrestException catch (error) {
          if (error.code != '23505') rethrow;
          await client
              .from('documentos')
              .update({'archivo_path': path, 'vence_el': venceElStr})
              .eq('transportista_id', userId)
              .eq('tipo', tipo.dbValue);
        }
      });

  /// Guarda los datos del vehículo y sube sus [fotos].
  static Future<void> guardarVehiculo({
    required String tipo,
    String? modelo,
    String? patente,
    double? volumenM3,
    int? cargaKg,
    required List<String> equipo,
    required List<PickedPhoto> fotos,
  }) => guard(() async {
        final bucket = client.storage.from('vehiculos');
        final paths = [for (var i = 1; i <= fotos.length; i++) '$userId/$i.jpg'];
        await Future.wait([
          for (final (i, foto) in fotos.indexed)
            bucket.uploadBinary(
              paths[i],
              foto.bytes,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: true,
              ),
            ),
        ]);
        final datos = {
          'tipo': tipo,
          'modelo': modelo,
          'patente': patente,
          'volumen_m3': volumenM3,
          'carga_kg': cargaKg,
          'equipo': equipo,
          'fotos': paths,
        };
        try {
          await client.from('vehiculos').insert({
            'transportista_id': userId,
            ...datos,
          });
        } on PostgrestException catch (error) {
          if (error.code != '23505') rethrow;
          await client
              .from('vehiculos')
              .update(datos)
              .eq('transportista_id', userId);
        }
      });

  /// Runs [action], turning any error into a [VerificacionFailure].
  static Future<T> guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on VerificacionFailure {
      rethrow;
    } on Exception catch (error) {
      debugPrint('Verificacion error: $error');
      throw failureFor(error);
    }
  }

  static VerificacionFailure failureFor(Object error) {
    if (error is StorageException) {
      return const VerificacionFailure('No pudimos subir el archivo.');
    }
    if (error is! PostgrestException) {
      return const VerificacionFailure(
        'No pudimos conectarnos. Revisá tu conexión y probá de nuevo.',
      );
    }
    return const VerificacionFailure('Algo salió mal. Probá de nuevo.');
  }
}
