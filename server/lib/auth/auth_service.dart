import 'dart:convert';
import 'dart:math';

class AuthTokenInfo {
  final String token;
  final String role;
  final String? barberId;
  final DateTime expiresAt;

  const AuthTokenInfo({
    required this.token,
    required this.role,
    this.barberId,
    required this.expiresAt,
  });

  bool get esAdmin => role == 'admin';

  bool get esBarbero => role == 'barbero';
}

class _TokenData {
  final String role;
  final String? barberId;
  final DateTime expiresAt;

  const _TokenData({
    required this.role,
    this.barberId,
    required this.expiresAt,
  });
}

class AuthService {
  final String adminUser;
  final String adminPassword;
  final Duration tokenTtl;
  final DateTime Function() _now;

  final Map<String, _TokenData> _tokens = {};

  AuthService({
    required this.adminUser,
    required this.adminPassword,
    required this.tokenTtl,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  String? login(String usuario, String password) {
    if (usuario != adminUser || password != adminPassword) {
      return null;
    }
    return createToken(role: 'admin');
  }

  String createToken({required String role, String? barberId}) {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final token = base64UrlEncode(bytes);

    _tokens[token] = _TokenData(
      role: role,
      barberId: barberId,
      expiresAt: _now().add(tokenTtl),
    );
    return token;
  }

  bool validate(String? token) => validateToken(token) != null;

  AuthTokenInfo? validateToken(String? token) {
    if (token == null || token.isEmpty) return null;

    final data = _tokens[token];
    if (data == null) return null;

    if (_now().isAfter(data.expiresAt)) {
      _tokens.remove(token);
      return null;
    }

    return AuthTokenInfo(
      token: token,
      role: data.role,
      barberId: data.barberId,
      expiresAt: data.expiresAt,
    );
  }

  void logout(String? token) {
    if (token == null) return;
    _tokens.remove(token);
  }

  DateTime? expiryFor(String token) => _tokens[token]?.expiresAt;
}
