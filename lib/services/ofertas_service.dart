import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/received_offer.dart';
import 'solicitudes_service.dart';

/// Offers received by the signed-in requester.
abstract final class OfertasService {
  // The columns are listed because some of these tables hide others.
  static const _request = 'id, numero, tipo, estado, fecha, franja, '
      'origen_zona, destino_zona, precio';
  static const _carrier = 'id, verificacion, trabajos_completados, creado_en, '
      'perfiles!transportistas_id_fkey'
      '(nombre, foto_path, promedio, cantidad_calificaciones), '
      'vehiculos(tipo, modelo, volumen_m3, carga_kg, equipo, fotos)';
  static const _offer = 'id, precio, nota, llegada, estado, creado_en, '
      'transportistas($_carrier)';

  static SupabaseClient get _client => SolicitudesService.client;

  static String _publicUrl(String bucket, String path) =>
      _client.storage.from(bucket).getPublicUrl(path);

  /// The user's active requests, newest first.
  static Future<List<PublishedRequest>> myRequests() =>
      SolicitudesService.guard(() async {
        final rows = await _client
            .from('solicitudes')
            .select('$_request, ofertas(estado)')
            // An approved carrier can also read other people's requests.
            .eq('solicitante_id', SolicitudesService.userId)
            .inFilter('estado', ['publicada', 'asignada'])
            .order('creado_en', ascending: false);
        return rows.map(PublishedRequest.fromJson).toList();
      });

  /// A request with the offers that can be chosen, or the chosen one.
  static Future<(PublishedRequest, List<ReceivedOffer>)> forRequest(
    String requestId,
  ) =>
      SolicitudesService.guard(() async {
        final row = await _client
            .from('solicitudes')
            .select('$_request, ofertas($_offer)')
            .eq('id', requestId)
            .eq('solicitante_id', SolicitudesService.userId)
            .inFilter('ofertas.estado', ['pendiente', 'elegida'])
            .order('creado_en', referencedTable: 'ofertas', ascending: true)
            .maybeSingle();
        if (row == null) {
          throw const RequestFailure('No encontramos esta solicitud.');
        }
        return (
          PublishedRequest.fromJson(row),
          [
            for (final offer in row['ofertas'] as List)
              ReceivedOffer.fromJson(offer as Map<String, dynamic>, _publicUrl),
          ],
        );
      });

  /// An offer and the request it was made for.
  static Future<(PublishedRequest, ReceivedOffer)> byId(String offerId) =>
      SolicitudesService.guard(() async {
        final row = await _client
            .from('ofertas')
            .select('$_offer, solicitudes($_request)')
            .eq('id', offerId)
            .maybeSingle();
        if (row == null) {
          throw const RequestFailure('No encontramos esta oferta.');
        }
        return (
          PublishedRequest.fromJson(row['solicitudes'] as Map<String, dynamic>),
          ReceivedOffer.fromJson(row, _publicUrl),
        );
      });

  /// Latest reviews of a carrier that have a comment.
  static Future<List<CarrierReview>> reviews(String carrierId) =>
      SolicitudesService.guard(() async {
        final rows = await _client
            .from('calificaciones')
            .select(
              'estrellas, comentario, creado_en, '
              'autor:perfiles!calificaciones_autor_id_fkey(nombre, foto_path)',
            )
            .eq('destinatario_id', carrierId)
            .not('comentario', 'is', null)
            .order('creado_en', ascending: false)
            .limit(5);
        return [
          for (final row in rows) CarrierReview.fromJson(row, _publicUrl),
        ];
      });

  /// Chooses an offer: the rest are rejected and the service is created.
  static Future<void> choose(String offerId) => SolicitudesService.guard(
        () async => await _client.rpc<String>(
          'elegir_oferta',
          params: {'oferta_id': offerId},
        ),
      );
}
