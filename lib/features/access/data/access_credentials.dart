import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';

/// Version 1 uses fixed, bounded Argon2id parameters. Never derive using
/// untrusted arbitrary memory/iteration values read from the database.
const credentialVersion = 1;
const _saltBytes = 16;
const _digestBytes = 32;

List<int> _randomBytes(int length) {
  final random = Random.secure();
  return List<int>.generate(length, (_) => random.nextInt(256));
}

String newCredentialSalt() => base64Encode(_randomBytes(_saltBytes));

List<int> _decode(String encoded, int length) {
  // Reject oversized data before allocating the decoded buffer.
  if (encoded.length != ((length + 2) ~/ 3) * 4) {
    throw const FormatException('Invalid verifier length');
  }
  final decoded = base64Decode(encoded);
  if (decoded.length != length || base64Encode(decoded) != encoded) {
    throw const FormatException('Invalid verifier encoding');
  }
  return decoded;
}

bool _equalDigests(List<int> left, List<int> right) {
  var difference = 0;
  for (var i = 0; i < _digestBytes; i++) {
    difference |= left[i] ^ right[i];
  }
  return difference == 0;
}

void validateVerifier(String salt, String digest, int version) {
  if (version != credentialVersion) {
    throw const FormatException('Unsupported credential version');
  }
  _decode(salt, _saltBytes);
  _decode(digest, _digestBytes);
}

Future<String> deriveCredential(String value, String salt) {
  if (value.length > 256) {
    throw const FormatException('Credential too long');
  }
  final bytes = _decode(salt, _saltBytes);
  // Only primitive data is captured by the isolate, never a SQLite handle.
  return Isolate.run(() => _derive(value, bytes));
}

Future<String> _derive(String value, List<int> salt) async {
  final algorithm = Argon2id(
    parallelism: 1,
    memory: 19456,
    iterations: 2,
    hashLength: _digestBytes,
  );
  final input = SecretKey(utf8.encode(value));
  try {
    final key = await algorithm.deriveKey(secretKey: input, nonce: salt);
    try {
      return base64Encode(await key.extractBytes());
    } finally {
      key.destroy();
    }
  } finally {
    input.destroy();
  }
}

bool verifyDigest(String expected, String actual) => _equalDigests(
  _decode(expected, _digestBytes),
  _decode(actual, _digestBytes),
);

/// 128 random bits, represented as 26 unpadded Base32 characters. Grouping
/// is for transcription only. A recovery key is never stored in plaintext.
final class RecoveryKey {
  RecoveryKey._(this.value);

  static const _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';
  final String value;

  static RecoveryKey generate() {
    final bytes = _randomBytes(16);
    var buffer = 0;
    var bits = 0;
    final output = StringBuffer();
    for (final byte in bytes) {
      buffer = (buffer << 8) | byte;
      bits += 8;
      while (bits >= 5) {
        bits -= 5;
        output.write(_alphabet[(buffer >> bits) & 31]);
      }
      buffer &= (1 << bits) - 1;
    }
    if (bits > 0) output.write(_alphabet[(buffer << (5 - bits)) & 31]);
    return RecoveryKey._(output.toString());
  }

  String get formatted =>
      RegExp('.{1,4}')
          .allMatches(value)
          .map((match) => match.group(0)!)
          .join('-');

  String get verifier => recoveryVerifier(value);
}

String recoveryVerifier(String input) {
  if (input.length > 64) {
    throw const FormatException('Invalid recovery key');
  }
  final canonical = input.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  // 128 bits occupy 26 characters; the last character has two zero pad bits.
  if (!RegExp(r'^[A-Z2-7]{25}[AEIMQUY4]$').hasMatch(canonical)) {
    throw const FormatException('Invalid recovery key');
  }
  return base64Encode(crypto.sha256.convert(utf8.encode(canonical)).bytes);
}
