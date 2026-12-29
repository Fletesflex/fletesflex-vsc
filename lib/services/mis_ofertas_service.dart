import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/my_offer.dart';
import 'auth_service.dart';

/// Error whose [message] can be shown to the user as is.
class MisOfertasFailure implements Exception {
  const MisOfertasFailure(this.message);
  final String message;
}

/// Offers the signed-in carrier sent. Whether an offer can be sent or
/// withdrawn is decided by database functions, never here.
abstract final class MisOfertasService {
  @visibleForTesting
  static SupabaseClient? testClient;
  static const testUserId = 'test-user';

  static SupabaseClient get client {
    if (testClient != null) return testClient!;
    if (AuthService.isDemo) {
      throw const MisOfertasFailure(
        'Modo demo: falta configurar Supabase para ofertar.',
      );
    }
    return Supabase.instance.client;
  }

  static String get userId {
    if (testClient != null) return testUserId;
    final id = client.auth.currentUser?.id;
    if (id == null) {
      throw const MisOfertasFailure('Tu sesión venció. Volvé a ingresar.');
    }
    return id;
  }

  static const _select = 'id, solicitud_id, precio, estado, creado_en, '
      'solicitudes(numero, tipo, origen_zona, destino_zona, fecha, lo_antes_posible), '
      'servicios(estado)';

  /// Sends a fixed-price offer for [solicitudId]. Returns the offer's id.
  static Future<String> enviar(
    String solicitudId, {
    required String llegada,
    String? nota,
  }) =>
      guard(
        () async => await client.rpc<String>(
          'enviar_oferta',
          params: {
            'solicitud_id': solicitudId,
            'llegada': llegada,
            'nota': nota,
          },
        ),
      );

  /// Withdraws an offer that's still pending.
  static Future<void> retirar(String ofertaId) => guard(
        () async => await client.rpc<void>(
          'retirar_oferta',
          params: {'oferta_id': ofertaId},
        ),
      );

  /// All offers the carrier sent, newest first.
  static Future<List<MyOffer>> mias() => guard(() async {
        final rows = await client
            .from('ofertas')
            .select(_select)
            .eq('transportista_id', userId)
            .order('creado_en', ascending: false);
        return [for (final row in rows) MyOffer.fromJson(row)];
      });

  /// A single offer the carrier sent.
  static Future<MyOffer?> obtener(String ofertaId) => guard(() async {
        final row = await client
            .from('ofertas')
            .select(_select)
            .eq('id', ofertaId)
            .maybeSingle();
        return row == null ? null : MyOffer.fromJson(row);
      });

  static Future<T> guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on MisOfertasFailure {
      rethrow;
    } on Exception catch (error) {
      debugPrint('Mis ofertas error: $error');
      throw failureFor(error);
    }
  }

  static MisOfertasFailure failureFor(Object error) {
    if (error is! PostgrestException) {
      return const MisOfertasFailure(
        'No pudimos conectarnos. Revisá tu conexión y probá de nuevo.',
      );
    }
    return switch (error.message) {
      'no_aprobado' => const MisOfertasFailure(
          'Todavía no estás aprobado como transportista.',
        ),
      'solicitud_no_disponible' => const MisOfertasFailure(
          'Esta solicitud ya no está disponible.',
        ),
      'solicitud_vencida' =>
        const MisOfertasFailure('La fecha de esta solicitud ya pasó.'),
      'oferta_propia' =>
        const MisOfertasFailure('No podés ofertar en tu propia solicitud.'),
      'oferta_duplicada' =>
        const MisOfertasFailure('Ya hiciste una oferta para esta solicitud.'),
      'oferta_no_disponible' =>
        const MisOfertasFailure('Esta oferta ya no está disponible.'),
      'datos_invalidos' =>
        const MisOfertasFailure('Revisá los datos e intentá de nuevo.'),
      'sin_sesion' =>
        const MisOfertasFailure('Tu sesión venció. Volvé a ingresar.'),
      _ => const MisOfertasFailure('Algo salió mal. Probá de nuevo.'),
    };
  }
}
