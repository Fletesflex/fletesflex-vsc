import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../routes.dart';
import '../utils/email.dart';
import 'app_config.dart';

/// Which side of the app an account uses.
enum UserRole { solicitante, transportista }

/// Error whose [message] can be shown to the user as is.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;
}

/// Email (one-time code) and Google sign-in, backed by Supabase Auth.
///
/// Without Supabase keys the app runs in demo mode: the screens can be
/// browsed, but no code is sent or checked.
abstract final class AuthService {
  /// Deep link that brings the user back from the browser on Android/iOS.
  /// Must match AndroidManifest.xml, Info.plist and the redirect URLs allowed
  /// in Supabase.
  static const _mobileRedirect = 'com.fletesflex.app://login-callback';

  static bool get isDemo => !AppConfig.isConfigured;

  static GoTrueClient get _auth => Supabase.instance.client.auth;

  static Future<void> initialize() async {
    if (isDemo) return;
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseKey,
    );
  }

  static Stream<AuthState> get changes =>
      isDemo ? const Stream.empty() : _auth.onAuthStateChange;

  /// Emails a one-time code, creating the account if it doesn't exist.
  static Future<void> sendCode(String email) async {
    final address = normalizeEmail(email);
    if (address == null) {
      throw const AuthFailure('Revisá el email: parece incompleto.');
    }
    if (isDemo) return;
    await _guard(() => _auth.signInWithOtp(email: address));
  }

  /// Checks the emailed [code]. On success [changes] emits the new session.
  static Future<void> verifyCode(String email, String code) async {
    if (isDemo) return;
    await _guard(
      () => _auth.verifyOTP(
        email: normalizeEmail(email),
        token: code,
        type: OtpType.email,
      ),
    );
  }

  /// Opens Google's sign-in page. On return [changes] emits the new session.
  static Future<void> signInWithGoogle() async {
    if (isDemo) {
      throw const AuthFailure(
        'Modo demo: falta configurar Supabase para entrar con Google.',
      );
    }
    final opened = await _guard(
      () => _auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: kIsWeb ? '${Uri.base.origin}/' : _mobileRedirect,
      ),
    );
    if (!opened) {
      throw const AuthFailure('No pudimos abrir Google. Probá de nuevo.');
    }
  }

  /// Remembers the chosen role. This only decides which home to show: users
  /// can edit it, so never use it for permissions on the server.
  static Future<void> saveRole(UserRole role) async {
    if (isDemo) return;
    await _guard(
      () => _auth.updateUser(UserAttributes(data: {'role': role.name})),
    );
  }

  /// First screen for a signed-in [user].
  static String routeFor(User user) => switch (user.userMetadata?['role']) {
        'solicitante' => AppRoutes.home,
        'transportista' => AppRoutes.transportistaSolicitudes,
        _ => AppRoutes.elegirRol,
      };

  /// Signs out and returns to the login screen.
  static Future<void> signOut(BuildContext context) async {
    final navigator = Navigator.of(context);
    if (!isDemo) {
      try {
        await _auth.signOut();
      } on Exception catch (error) {
        // The local session is already gone; only the server call failed.
        debugPrint('Sign-out request failed: $error');
      }
    }
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Exception catch (error) {
      debugPrint('Auth error: $error');
      throw AuthFailure(messageFor(error));
    }
  }

  static String messageFor(Object error) {
    if (error is AuthRetryableFetchException) {
      return 'No pudimos conectarnos. Revisá tu conexión y probá de nuevo.';
    }
    final code = error is AuthException ? error.code : null;
    return switch (code) {
      'otp_expired' => 'El código es incorrecto o venció.',
      'over_email_send_rate_limit' ||
      'over_request_rate_limit' =>
        'Hiciste muchos intentos. Esperá un momento y probá de nuevo.',
      'email_address_invalid' => 'Revisá el email: no parece válido.',
      'email_address_not_authorized' =>
        'Todavía no podemos enviar códigos a ese email.',
      'email_provider_disabled' ||
      'provider_disabled' ||
      'validation_failed' =>
        'Este método de ingreso todavía no está habilitado.',
      _ => 'Algo salió mal. Probá de nuevo.',
    };
  }
}
