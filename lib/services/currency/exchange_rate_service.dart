import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/drift_service.dart';

/// All dashboard / report figures are expressed in this currency.
const String baseCurrencyCode = 'UGX';

/// Sensible starting rates, expressed as UGX units per 1 unit of the code.
/// These are seeded once, only when no row exists for that code — a rate the
/// user has edited is never overwritten on a later launch.
const Map<String, double> defaultExchangeRates = <String, double>{
  'UGX': 1.0,
  'USD': 3650.0,
  'KES': 24.0,
};

/// Manual exchange rates. No network calls: the user is the only source of
/// truth for every rate in [defaultExchangeRates] and any added code.
class ExchangeRateService {
  ExchangeRateService(this._db);

  static final ExchangeRateService instance =
      ExchangeRateService(DriftService.instance);

  final AppDatabase _db;

  static String normalizeCode(String code) => code.trim().toUpperCase();

  /// Insert the defaults that have never been saved before.
  Future<void> seedDefaultsIfNeeded() async {
    for (final entry in defaultExchangeRates.entries) {
      final existing = await (_db.select(_db.exchangeRates)
            ..where((tbl) => tbl.currencyCode.equals(entry.key)))
          .getSingleOrNull();
      if (existing == null) {
        await _db.into(_db.exchangeRates).insert(ExchangeRatesCompanion.insert(
              currencyCode: entry.key,
              rate: entry.value,
              updatedAt: DateTime.now(),
            ));
      }
    }
  }

  /// Current rates, always including the identity rate for the base currency.
  Future<Map<String, double>> getAllRates() async {
    await seedDefaultsIfNeeded();
    final rows = await _db.select(_db.exchangeRates).get();
    return <String, double>{
      baseCurrencyCode: 1.0,
      for (final row in rows) row.currencyCode: row.rate,
    };
  }

  /// Last time each rate was saved (for display in the settings screen).
  Future<Map<String, DateTime>> getLastUpdated() async {
    final rows = await _db.select(_db.exchangeRates).get();
    return <String, DateTime>{
      for (final row in rows) row.currencyCode: row.updatedAt,
    };
  }

  Future<double> getRate(String currencyCode) async {
    final rates = await getAllRates();
    return rates[normalizeCode(currencyCode)] ?? 1.0;
  }

  /// Persist a user-entered rate. UGX is the base and stays at 1.0.
  Future<void> setRate(String currencyCode, double rate) async {
    final code = normalizeCode(currencyCode);
    if (code == baseCurrencyCode) return;
    if (!rate.isFinite || rate <= 0) {
      throw ArgumentError.value(
          rate, 'rate', 'Rate must be positive and finite');
    }
    await _db.into(_db.exchangeRates).insert(
          ExchangeRatesCompanion.insert(
            currencyCode: code,
            rate: rate,
            updatedAt: DateTime.now(),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  Future<double> toBase(double amount, String currencyCode) async {
    final rates = await getAllRates();
    return convertToBase(amount, currencyCode, rates);
  }

  /// Pure conversion helper — safe to unit test without a database.
  ///
  /// Unknown codes and non-positive rates fall back to the identity rate so a
  /// missing/manual rate can never drop or explode a reported amount.
  static double convertToBase(
    double amount,
    String currencyCode,
    Map<String, double> rates,
  ) {
    if (!amount.isFinite) return 0.0;
    final code = normalizeCode(currencyCode);
    if (code.isEmpty || code == baseCurrencyCode) return amount;

    final rate = rates[code] ?? 1.0;
    if (!rate.isFinite || rate <= 0) return amount;
    return amount * rate;
  }
}

/// Raw rate rows; seeding happens once before the stream starts.
final _exchangeRateRowsProvider =
    StreamProvider<List<ExchangeRateData>>((ref) async* {
  await ExchangeRateService.instance.seedDefaultsIfNeeded();
  yield* DriftService.instance
      .select(DriftService.instance.exchangeRates)
      .watch();
});

/// Watch this to rebuild dashboards/reports whenever a rate is edited.
final exchangeRatesProvider = StreamProvider<Map<String, double>>((ref) {
  final rows =
      ref.watch(_exchangeRateRowsProvider).value ?? const <ExchangeRateData>[];
  return Stream<Map<String, double>>.value(<String, double>{
    baseCurrencyCode: 1.0,
    for (final row in rows) row.currencyCode: row.rate,
  });
});

/// Last-updated timestamps keyed by currency code, for the settings UI.
final exchangeRateTimestampsProvider =
    StreamProvider<Map<String, DateTime>>((ref) {
  final rows =
      ref.watch(_exchangeRateRowsProvider).value ?? const <ExchangeRateData>[];
  return Stream<Map<String, DateTime>>.value(<String, DateTime>{
    for (final row in rows) row.currencyCode: row.updatedAt,
  });
});
