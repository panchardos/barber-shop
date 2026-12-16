import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class PasswordHasher {
  static const int _iteraciones = 10000;

  static String generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  static String hashPassword(String password, String salt) {
    final saltBytes = base64Url.decode(salt);
    final hmac = Hmac(sha256, utf8.encode(password));
    var u = hmac.convert([...saltBytes, 0, 0, 0, 1]).bytes;
    final result = Uint8List.fromList(u);

    for (var i = 1; i < _iteraciones; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }

    return base64UrlEncode(result);
  }

  static bool verifyPassword({
    required String password,
    required String hash,
    required String salt,
  }) {
    if (hash.isEmpty || salt.isEmpty) return false;
    try {
      final calculado = hashPassword(password, salt);
      return _tiempoConstante(calculado, hash);
    } catch (_) {
      return false;
    }
  }

  static bool _tiempoConstante(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
