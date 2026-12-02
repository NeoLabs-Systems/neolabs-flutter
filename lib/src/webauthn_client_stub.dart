import 'webauthn_client.dart';

NeoWebAuthnClient createPlatformWebAuthnClient() => _StubWebAuthnClient();

class _StubWebAuthnClient implements NeoWebAuthnClient {
  @override
  bool get isSupported => false;

  @override
  Future<Map<String, dynamic>> createCredential(Map<String, dynamic> options) {
    throw const NeoWebAuthnException(
      'Security keys are only supported in a secure web browser.',
    );
  }

  @override
  Future<Map<String, dynamic>> getAssertion(Map<String, dynamic> options) {
    throw const NeoWebAuthnException(
      'Security keys are only supported in a secure web browser.',
    );
  }
}
