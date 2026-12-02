import 'account_client.dart';

/// Where an app serves its admin user-provisioning and credential-recovery
/// routes. Defaults match NeoAgent and NeoCloud (`/api/admin/users...`);
/// NeoRouter and NeoRecall pass `/api/v1/...`.
class NeoAdminUsersRoutes {
  const NeoAdminUsersRoutes({
    this.createUser = const NeoAccountRoute('POST', '/api/admin/users'),
    this.resetPassword = const NeoAccountRoute(
      'POST',
      '/api/admin/users/{id}/password',
    ),
    this.createLoginLink = const NeoAccountRoute(
      'POST',
      '/api/admin/users/{id}/login-link',
    ),
    this.redeemLoginLink = const NeoAccountRoute(
      'POST',
      '/api/auth/login-link',
    ),
  });

  /// Preset for `/api/v1/...` apps (NeoRouter, NeoRecall).
  const NeoAdminUsersRoutes.v1({
    this.createUser = const NeoAccountRoute('POST', '/api/v1/admin/users'),
    this.resetPassword = const NeoAccountRoute(
      'POST',
      '/api/v1/admin/users/{id}/reset-password',
    ),
    this.createLoginLink = const NeoAccountRoute(
      'POST',
      '/api/v1/admin/users/{id}/login-link',
    ),
    this.redeemLoginLink = const NeoAccountRoute(
      'POST',
      '/api/v1/auth/login-link',
    ),
  });

  final NeoAccountRoute createUser,
      resetPassword,
      createLoginLink,
      redeemLoginLink;
}

/// Result of an admin user creation.
class NeoCreatedUserResult {
  const NeoCreatedUserResult({
    required this.raw,
    this.temporaryPassword,
    this.mustChangePassword = false,
  });

  final Map<String, dynamic> raw;
  final String? temporaryPassword;
  final bool mustChangePassword;
}

/// Result of an admin password reset.
class NeoResetPasswordResult {
  const NeoResetPasswordResult({
    required this.raw,
    this.temporaryPassword,
    this.mustChangePassword = false,
  });

  final Map<String, dynamic> raw;
  final String? temporaryPassword;
  final bool mustChangePassword;
}

/// Result of minting a one-time login link.
class NeoLoginLinkResult {
  const NeoLoginLinkResult({
    required this.link,
    required this.token,
    required this.expiresAt,
  });

  final String link;
  final String token;
  final String expiresAt;
}

/// Shared client for admin user provisioning and credential recovery.
/// Uses the host app's [NeoAccountTransport] so auth headers and error
/// handling stay app-native.
class NeoAdminUsersClient {
  const NeoAdminUsersClient(
    this.transport, {
    this.routes = const NeoAdminUsersRoutes(),
  });

  final NeoAccountTransport transport;
  final NeoAdminUsersRoutes routes;

  String _withId(String template, String userId) =>
      template.replaceAll('{id}', Uri.encodeComponent(userId));

  Future<NeoCreatedUserResult> createUser({
    required String username,
    String email = '',
    String displayName = '',
    bool isAdmin = false,
    String? password,
    Map<String, dynamic>? extra,
  }) async {
    final body = <String, dynamic>{
      'username': username.trim(),
      if (email.trim().isNotEmpty) 'email': email.trim(),
      if (displayName.trim().isNotEmpty) 'displayName': displayName.trim(),
      'isAdmin': isAdmin,
      'role': isAdmin ? 'admin' : 'user',
      if (password != null && password.isNotEmpty) 'password': password,
      ...?extra,
    };
    final res = await transport.json(
      routes.createUser.method,
      routes.createUser.path,
      body: body,
    );
    return NeoCreatedUserResult(
      raw: res,
      temporaryPassword: res['temporaryPassword'] as String?,
      mustChangePassword: res['mustChangePassword'] == true,
    );
  }

  Future<NeoResetPasswordResult> resetPassword(
    String userId, {
    String? password,
    bool? mustChangePassword,
  }) async {
    final body = <String, dynamic>{
      if (password != null && password.isNotEmpty) 'password': password,
      if (mustChangePassword != null) 'mustChangePassword': mustChangePassword,
    };
    final res = await transport.json(
      routes.resetPassword.method,
      _withId(routes.resetPassword.path, userId),
      body: body,
    );
    return NeoResetPasswordResult(
      raw: res,
      temporaryPassword: res['temporaryPassword'] as String?,
      mustChangePassword: res['mustChangePassword'] == true,
    );
  }

  Future<NeoLoginLinkResult> createLoginLink(String userId) async {
    final res = await transport.json(
      routes.createLoginLink.method,
      _withId(routes.createLoginLink.path, userId),
      body: const <String, dynamic>{},
    );
    return NeoLoginLinkResult(
      link: (res['link'] ?? '').toString(),
      token: (res['token'] ?? '').toString(),
      expiresAt: (res['expiresAt'] ?? '').toString(),
    );
  }

  Future<Map<String, dynamic>> redeemLoginLink(String token) => transport.json(
    routes.redeemLoginLink.method,
    routes.redeemLoginLink.path,
    body: <String, dynamic>{'token': token.trim()},
  );
}
