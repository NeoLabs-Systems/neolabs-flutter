import 'webauthn_client_stub.dart'
    if (dart.library.js_interop) 'webauthn_client_web.dart';

/// Raised when a security key / passkey ceremony fails or the user cancels it.
class NeoWebAuthnException implements Exception {
  const NeoWebAuthnException(this.message, {this.cancelled = false});

  final String message;
  final bool cancelled;

  @override
  String toString() => message;
}

/// Bridge to the platform WebAuthn authenticator API used for passkey and
/// security key registration and sign-in.
abstract class NeoWebAuthnClient {
  /// Whether this runtime can execute a WebAuthn ceremony.
  bool get isSupported;

  /// Runs `navigator.credentials.create` and returns the attestation JSON.
  Future<Map<String, dynamic>> createCredential(Map<String, dynamic> options);

  /// Runs `navigator.credentials.get` and returns the assertion JSON.
  Future<Map<String, dynamic>> getAssertion(Map<String, dynamic> options);
}

/// Creates the platform [NeoWebAuthnClient] (browser implementation on web,
/// unsupported stub elsewhere).
NeoWebAuthnClient createNeoWebAuthnClient() => createPlatformWebAuthnClient();
