import 'dart:convert';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Client-side AES-256-GCM envelope encryption for private cloud backups.
///
/// Keys stay strictly on-device inside OS Keychain/Keystore via
/// [FlutterSecureStorage] unless explicitly exported by the user for recovery.
class SyncCryptoService {
  SyncCryptoService({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  static const String _keyStorageName = 'dz_cloud_backup_aes_key_b64';
  final FlutterSecureStorage _secureStorage;
  final AesGcm _cipher = AesGcm.with256bits();

  Future<SecretKey> getOrCreateMasterKey() async {
    final existingB64 = await _secureStorage.read(key: _keyStorageName);
    if (existingB64 != null && existingB64.isNotEmpty) {
      return SecretKey(base64Decode(existingB64));
    }
    final generated = await _cipher.newSecretKey();
    final bytes = await generated.extractBytes();
    await _secureStorage.write(
      key: _keyStorageName,
      value: base64Encode(bytes),
    );
    return SecretKey(bytes);
  }

  Future<String> exportBackupKeyBase64() async {
    final key = await getOrCreateMasterKey();
    final bytes = await key.extractBytes();
    return base64Encode(bytes);
  }

  Future<void> importBackupKeyBase64(String keyB64) async {
    final decoded = base64Decode(keyB64.trim());
    if (decoded.length != 32) {
      throw const FormatException('AES-256 key must decode to 32 bytes.');
    }
    await _secureStorage.write(
      key: _keyStorageName,
      value: base64Encode(decoded),
    );
  }

  /// Encrypts [payload] into a versioned JSON envelope string.
  Future<String> encryptPayload(
    Map<String, Object?> payload, {
    SecretKey? overrideKey,
  }) async {
    final key = overrideKey ?? await getOrCreateMasterKey();
    final plaintext = utf8.encode(jsonEncode(payload));
    final box = await _cipher.encrypt(plaintext, secretKey: key);

    return jsonEncode(<String, Object>{
      'v': 1,
      'alg': 'aes-256-gcm',
      'nonce': base64Encode(box.nonce),
      'cipherText': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    });
  }

  /// Decrypts and authenticates an AES-256-GCM envelope produced by [encryptPayload].
  Future<Map<String, Object?>> decryptPayload(
    String envelopeJson, {
    SecretKey? overrideKey,
  }) async {
    final key = overrideKey ?? await getOrCreateMasterKey();
    final decoded = jsonDecode(envelopeJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid encrypted envelope format.');
    }

    final box = SecretBox(
      Uint8List.fromList(base64Decode(decoded['cipherText'] as String)),
      nonce: base64Decode(decoded['nonce'] as String),
      mac: Mac(base64Decode(decoded['mac'] as String)),
    );

    final clearBytes = await _cipher.decrypt(box, secretKey: key);
    final raw = jsonDecode(utf8.decode(clearBytes));
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Decrypted payload is not a JSON map.');
    }
    return Map<String, Object?>.from(raw);
  }
}
