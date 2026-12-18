import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class PasswordHasher {
  static const _iterations = 30000;
  static const _keyLength = 32;

  static String hash(String password, String salt) {
    final key = utf8.encode(password);
    final saltBytes = utf8.encode(salt);
    final block = Uint8List(saltBytes.length + 4)
      ..setRange(0, saltBytes.length, saltBytes)
      ..setRange(saltBytes.length, saltBytes.length + 4, [0, 0, 0, 1]);
    final hmac = Hmac(sha256, key);
    var u = hmac.convert(block).bytes;
    final result = Uint8List.fromList(u);
    for (var i = 1; i < _iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < _keyLength; j++) {
        result[j] ^= u[j];
      }
    }
    return base64UrlEncode(result);
  }
}
