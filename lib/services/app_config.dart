/// Build-time configuration, supplied with
/// `--dart-define-from-file=config/supabase.json`
/// (see `config/supabase.example.json`).
///
/// Only public values belong here: anything in this file ships inside the app.
abstract final class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Publishable ("sb_publishable_…") key. Never the secret/service_role key.
  static const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static const isConfigured = supabaseUrl != '' && supabaseKey != '';
}
