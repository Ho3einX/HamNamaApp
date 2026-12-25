/// Build-time configuration. Nothing environment-specific is hard-coded in source:
/// every value comes from `--dart-define` / `--dart-define-from-file=config/<env>.json`.
abstract final class AppConfig {
  /// Backend base URL, e.g. `https://api.hamnama.ir`. Must be https in release builds.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:3000');

  /// Base64 SHA-256 of the backend's RSA public key (SPKI DER), printed by `npm run keys:generate`.
  /// The transport handshake refuses any key that does not match (key pinning). Several pins may be given
  /// separated by commas to allow key rotation without breaking installed apps.
  static const rsaKeyPins = String.fromEnvironment('RSA_KEY_PINS');

  /// Optional SHA-256 pins (base64) of the TLS leaf/intermediate public keys. Empty = platform validation only.
  static const tlsPins = String.fromEnvironment('TLS_PINS');

  /// Host used for invitation links (Android App Links / iOS Universal Links): `https://<host>/room/<token>`
  static const deepLinkHost = String.fromEnvironment('DEEP_LINK_HOST', defaultValue: 'hamnama.ir');

  /// Custom scheme fallback: `hamnama://room/<token>`
  static const deepLinkScheme = 'hamnama';

  /// Release builds refuse plain HTTP unless this is explicitly set (for staging on a LAN only).
  static const allowInsecureHttp = bool.fromEnvironment('ALLOW_INSECURE_HTTP');

  /// Staging only: with no RSA_KEY_PINS, pin the server key seen on first launch and refuse any other key after
  /// (trust on first use). Production builds must ship RSA_KEY_PINS instead.
  static const trustOnFirstUse = bool.fromEnvironment('TRUST_ON_FIRST_USE');

  static const isRelease = bool.fromEnvironment('dart.vm.product');

  static List<String> get rsaPins => rsaKeyPins.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  static List<String> get tlsPinList => tlsPins.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  static void validate() {
    final uri = Uri.parse(apiBaseUrl);
    if (isRelease && uri.scheme != 'https' && !allowInsecureHttp) {
      throw StateError('API_BASE_URL must use https in release builds');
    }
    if (isRelease && rsaPins.isEmpty && !trustOnFirstUse) {
      throw StateError('RSA_KEY_PINS is required in release builds');
    }
  }

  static String inviteLink(String token) => 'https://$deepLinkHost/room/$token';
}
