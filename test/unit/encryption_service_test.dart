import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ventures/services/security/encryption_service.dart';

void main() {
  group('EncryptionService.hashPIN', () {
    test('same salt + pin produces a stable hash', () {
      const pin = '1234';
      const salt = 'fixed_test_salt';
      expect(
        EncryptionService.hashPIN(pin, salt: salt),
        EncryptionService.hashPIN(pin, salt: salt),
      );
    });

    test('different salts produce different hashes', () {
      final hashA = EncryptionService.hashPIN('1234', salt: 'saltA');
      final hashB = EncryptionService.hashPIN('1234', salt: 'saltB');
      expect(hashA, isNot(hashB));
    });

    test('default static salt is used when salt is omitted', () {
      final withNull = EncryptionService.hashPIN('1234', salt: null);
      final withDefault = EncryptionService.hashPIN('1234');
      expect(withNull, withDefault);
    });

    test('generatePinSalt produces unique salts', () {
      expect(EncryptionService.generatePinSalt(),
          isNot(EncryptionService.generatePinSalt()));
    });

    test('legacy hash (sha256 of inome_pin_<pin>) remains the old format',
        () {
      final legacy = EncryptionService.hashString('inome_pin_1234');
      expect(legacy, hasLength(64));
    });
  });

  group('EncryptionService general helpers', () {
    test('hashString round-trip', () {
      final h = EncryptionService.hashString('hello');
      expect(h, hasLength(64));
      expect(h, EncryptionService.hashString('hello'));
      expect(h, isNot(EncryptionService.hashString('hellp')));
    });

    test('generateSalt produces unique base64 values', () {
      expect(EncryptionService.generateSalt(),
          isNot(EncryptionService.generateSalt()));
    });
  });
}