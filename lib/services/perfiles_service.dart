import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';

/// Public profile data.
abstract final class PerfilesService {
  /// First name of the signed-in user. Empty if they haven't set it or it
  /// can't be loaded: it's only used to greet them.
  static Future<String> myName() async {
    if (AuthService.isDemo) return '';
    final client = Supabase.instance.client;
    final id = client.auth.currentUser?.id;
    if (id == null) return '';
    try {
      final row = await client
          .from('perfiles')
          .select('nombre')
          .eq('id', id)
          .single();
      return row['nombre'] as String;
    } on Exception catch (error) {
      debugPrint('Profile error: $error');
      return '';
    }
  }

  /// Name and profile-photo URL of the signed-in user, to greet them.
  /// `('', null)` if they haven't set them or they can't be loaded.
  static Future<(String, String?)> myNameAndPhoto() async {
    if (AuthService.isDemo) return ('', null);
    final client = Supabase.instance.client;
    final id = client.auth.currentUser?.id;
    if (id == null) return ('', null);
    try {
      final row = await client
          .from('perfiles')
          .select('nombre, foto_path')
          .eq('id', id)
          .single();
      final fotoPath = row['foto_path'] as String?;
      final fotoUrl = fotoPath == null
          ? null
          : client.storage.from('fotos-perfil').getPublicUrl(fotoPath);
      return (row['nombre'] as String, fotoUrl);
    } on Exception catch (error) {
      debugPrint('Profile error: $error');
      return ('', null);
    }
  }
}
