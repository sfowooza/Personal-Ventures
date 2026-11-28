import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ventures/services/currency/exchange_rate_service.dart';

void main() {
  const rates = <String, double>{
    'UGX': 1.0,
    'USD': 3650.0,
    'KES': 24.0,
  };

  double convert(double amount, String code, [Map<String, double>? overrides]) {
    final effective = <String, double>{...rates, ...?overrides};
    return ExchangeRateService.convertToBase(amount, code, effective);
  }

  group('ExchangeRateService.convertToBase', () {
    test('UGX is the identity rate', () {
      expect(convert(25000, 'UGX'), 25000.0);
      expect(convert(0, 'UGX'), 0.0);
    });

    test('currency codes are normalized before lookup', () {
      expect(convert(100, 'usd'), convert(100, 'USD'));
      expect(convert(100, ' kEs '), convert(100, 'KES'));
      expect(convert(100, ''), 100.0);
    });

    test('converts USD amounts into UGX', () {
      expect(convert(2, 'USD'), 7300.0);
      expect(convert(0.5, 'USD'), 1825.0);
    });

    test('converts KES amounts into UGX', () {
      expect(convert(1000, 'KES'), 24000.0);
    });

    test('unknown currency falls back to identity instead of dropping value',
        () {
      expect(convert(500, 'XYZ'), 500.0);
    });

    test('manual override replaces the default rate', () {
      expect(convert(10, 'USD'), 36500.0);
      expect(
        convert(10, 'USD', const <String, double>{'USD': 4000.0}),
        40000.0,
      );
    });

    test('zero and negative rates are ignored', () {
      expect(convert(100, 'USD', const <String, double>{'USD': 0}), 100.0);
      expect(convert(100, 'KES', const <String, double>{'KES': -3}), 100.0);
    });

    test('non-finite rates and amounts are safe', () {
      expect(
        convert(100, 'USD', const <String, double>{'USD': double.infinity}),
        100.0,
      );
      expect(
        convert(100, 'USD', const <String, double>{'USD': double.nan}),
        100.0,
      );
      expect(convert(double.nan, 'USD'), 0.0);
    });
  });
}
