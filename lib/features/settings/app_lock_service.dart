import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

/// Handles salted PIN hashing in Android Keystore-backed secure storage and
/// biometric authentication via `local_auth`.
class AppLockService {
  /// Creates an [AppLockService].
  AppLockService({
    FlutterSecureStorage? storage,
    LocalAuthentication? localAuth,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _localAuth = localAuth ?? LocalAuthentication();

  final FlutterSecureStorage _storage;
  final LocalAuthentication _localAuth;

  static const String _pinHashKey = 'rupee_glass_pin_hash_v1';
  static const String _pinSaltKey = 'rupee_glass_pin_salt_v1';

  /// Pure helper computing salted SHA-256 digest of [pin] + [salt].
  static String hashPin(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin');
    return sha256.convert(bytes).toString();
  }

  /// Whether a PIN has been configured.
  Future<bool> hasPin() async {
    final hash = await _storage.read(key: _pinHashKey);
    return hash != null && hash.isNotEmpty;
  }

  /// Stores a newly configured [pin] securely.
  Future<void> setPin(String pin) async {
    final rng = Random.secure();
    final saltBytes = List<int>.generate(16, (_) => rng.nextInt(256));
    final salt = base64UrlEncode(saltBytes);
    final digest = hashPin(pin, salt);
    await _storage.write(key: _pinSaltKey, value: salt);
    await _storage.write(key: _pinHashKey, value: digest);
  }

  /// Verifies [pin] against stored salted hash.
  Future<bool> verifyPin(String pin) async {
    final salt = await _storage.read(key: _pinSaltKey);
    final expected = await _storage.read(key: _pinHashKey);
    if (salt == null || expected == null) return false;
    return hashPin(pin, salt) == expected;
  }

  /// Clears stored PIN credentials.
  Future<void> clearPin() async {
    await _storage.delete(key: _pinSaltKey);
    await _storage.delete(key: _pinHashKey);
  }

  /// Returns whether the Android device supports biometrics or device lock.
  Future<bool> canUseBiometrics() async {
    try {
      return await _localAuth.isDeviceSupported() ||
          await _localAuth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  /// Prompts native biometric authentication.
  Future<bool> authenticateBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Unlock Paisa.sh',
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
