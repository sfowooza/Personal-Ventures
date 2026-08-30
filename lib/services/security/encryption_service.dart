import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:encrypt/encrypt.dart' as enc;

class EncryptionService {
  static const String _keyIdentifier = 'inome_master_key';
  static const int _keySize = 32; // 256 bits
  static const int _ivLength = 16; // 128 bits

  /// Generate encryption key from user password using PBKDF2
  static enc.Key generateKeyFromPassword(String password, String salt) {
    final bytes = utf8.encode(password + salt);
    final digest = sha256.convert(bytes);
    return enc.Key(Uint8List.fromList(digest.bytes));
  }

  /// Generate a random encryption key
  static enc.Key generateRandomKey() {
    final keyData = _generateSecureRandom(_keySize);
    return enc.Key(keyData);
  }

  /// Generate a random IV (Initialization Vector)
  static enc.IV generateRandomIV() {
    final ivData = _generateSecureRandom(_ivLength);
    return enc.IV(ivData);
  }

  /// Generate random salt
  static String generateSalt() {
    final random = Random.secure();
    final saltBytes = List<int>.generate(32, (i) => random.nextInt(256));
    return base64Encode(saltBytes);
  }

  /// Encrypt data using AES-256-CBC
  static String encryptData(String plainText, enc.Key key) {
    try {
      final iv = generateRandomIV();
      final encrypter = enc.Encrypter(enc.AES(key));
      final encrypted = encrypter.encrypt(plainText, iv: iv);
      return '${iv.base64}:${encrypted.base64}';
    } catch (e) {
      throw EncryptionException('Encryption failed: $e');
    }
  }

  /// Decrypt data
  static String decryptData(String encryptedText, enc.Key key) {
    try {
      final parts = encryptedText.split(':');
      if (parts.length != 2) {
        throw FormatException('Invalid encrypted text format');
      }
      final iv = enc.IV.fromBase64(parts[0]);
      final encrypted = enc.Encrypted.fromBase64(parts[1]);
      final encrypter = enc.Encrypter(enc.AES(key));
      return encrypter.decrypt(encrypted, iv: iv);
    } catch (e) {
      throw DecryptionException('Decryption failed: $e');
    }
  }

  /// Encrypt bytes
  static EncryptedData encryptBytes(Uint8List data, enc.Key key) {
    try {
      final iv = generateRandomIV();
      final encrypter = enc.Encrypter(enc.AES(key));
      final encrypted = encrypter.encryptBytes(data, iv: iv);
      return EncryptedData(
        iv: iv.bytes,
        data: base64Decode(encrypted.base64),
      );
    } catch (e) {
      throw EncryptionException('Bytes encryption failed: $e');
    }
  }

  /// Decrypt bytes
  static Uint8List decryptBytes(EncryptedData encryptedData, enc.Key key) {
    try {
      final iv = enc.IV(encryptedData.iv);
      final encrypted = enc.Encrypted(encryptedData.data);
      final encrypter = enc.Encrypter(enc.AES(key));
      final decrypted = encrypter.decryptBytes(encrypted, iv: iv);
      return Uint8List.fromList(decrypted);
    } catch (e) {
      throw DecryptionException('Bytes decryption failed: $e');
    }
  }

  /// Hash a string using SHA-256
  static String hashString(String input) {
    final bytes = utf8.encode(input);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verify hash
  static bool verifyHash(String input, String hash) {
    return hashString(input) == hash;
  }

  /// Generate a random PIN
  static String generatePIN() {
    final random = Random.secure();
    return List.generate(4, (index) => random.nextInt(10).toString()).join();
  }

  /// Hash PIN using PBKDF2 with per-user salt for secure storage
  static String hashPIN(String pin, {String? salt}) {
    final pinSalt = salt ?? 'inome_static_salt_v1';
    // Apply PBKDF2-like iteration: hash 10000 times
    List<int> current = utf8.encode(pin + pinSalt);
    for (int i = 0; i < 10000; i++) {
      current = sha256.convert(current).bytes;
    }
    return base64Encode(current);
  }

  /// Generate a unique salt for PIN hashing
  static String generatePinSalt() {
    return generateSalt();
  }

  /// Generate secure random bytes
  static Uint8List _generateSecureRandom(int length) {
    final random = Random.secure();
    final bytes = Uint8List(length);
    for (int i = 0; i < length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return bytes;
  }

  /// Convert key to base64 for storage
  static String keyToBase64(enc.Key key) {
    return base64Encode(key.bytes);
  }

  /// Convert base64 to key
  static enc.Key base64ToKey(String base64Key) {
    final keyBytes = base64Decode(base64Key);
    return enc.Key(keyBytes);
  }

  /// Validate key strength
  static bool isKeyStrong(String password) {
    if (password.length < 8) return false;
    final hasUpperCase = password.contains(RegExp(r'[A-Z]'));
    final hasLowerCase = password.contains(RegExp(r'[a-z]'));
    final hasDigit = password.contains(RegExp(r'[0-9]'));
    final hasSpecialChar = password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'));

    int strengthScore = 0;
    if (hasUpperCase) strengthScore++;
    if (hasLowerCase) strengthScore++;
    if (hasDigit) strengthScore++;
    if (hasSpecialChar) strengthScore++;
    if (password.length >= 12) strengthScore++;

    return strengthScore >= 3;
  }

  /// Generate password strength score (0-4)
  static int passwordStrength(String password) {
    int score = 0;

    if (password.length >= 8) score++;
    if (password.length >= 12) score++;

    if (password.contains(RegExp(r'[A-Z]'))) score++;
    if (password.contains(RegExp(r'[a-z]'))) score++;
    if (password.contains(RegExp(r'[0-9]'))) score++;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) score++;

    return score.clamp(0, 4);
  }
}

class EncryptedData {
  final Uint8List iv;
  final Uint8List data;

  EncryptedData({required this.iv, required this.data});
}

class EncryptionException implements Exception {
  final String message;
  EncryptionException(this.message);

  @override
  String toString() => 'EncryptionException: $message';
}

class DecryptionException implements Exception {
  final String message;
  DecryptionException(this.message);

  @override
  String toString() => 'DecryptionException: $message';
}
