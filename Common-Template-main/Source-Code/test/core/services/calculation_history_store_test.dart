import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:harvest_crate_estimator/core/models/harvest_calculation.dart';
import 'package:harvest_crate_estimator/core/services/calculation_history_store.dart';

void main() {
  late SharedPreferences preferences;
  late CalculationHistoryStore store;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    store = CalculationHistoryStore(preferences);
  });

  test('saves and reloads an estimate from local preferences', () async {
    final calculation = HarvestCalculation(
      id: 'estimate-1',
      produce: 'Tomato',
      produceWeightKg: 127,
      crateCapacityKg: 25,
      requiredCrates: 6,
      calculatedAt: DateTime.utc(2026, 12, 28),
    );

    await store.save(calculation);

    final loaded = await store.load();
    expect(loaded, hasLength(1));
    expect(loaded.single.id, calculation.id);
    expect(loaded.single.produce, calculation.produce);
    expect(loaded.single.produceWeightKg, calculation.produceWeightKg);
    expect(loaded.single.requiredCrates, calculation.requiredCrates);
  });

  test('loads older estimates without a produce field', () {
    final calculation = HarvestCalculation.fromJson({
      'id': 'legacy-estimate',
      'produceWeightKg': 127,
      'crateCapacityKg': 25,
      'requiredCrates': 6,
      'calculatedAt': '2026-12-28T00:00:00.000Z',
    });

    expect(calculation.produce, 'Produce');
  });

  test('keeps new estimates first and deletes selected estimates', () async {
    final first = HarvestCalculation(
      id: 'estimate-1',
      produceWeightKg: 127,
      crateCapacityKg: 25,
      requiredCrates: 6,
      calculatedAt: DateTime.utc(2026, 12, 28),
    );
    final second = HarvestCalculation(
      id: 'estimate-2',
      produceWeightKg: 50,
      crateCapacityKg: 25,
      requiredCrates: 2,
      calculatedAt: DateTime.utc(2026, 12, 29),
    );

    await store.save(first);
    await store.save(second);
    await store.delete(second.id);

    final loaded = await store.load();
    expect(loaded, hasLength(1));
    expect(loaded.single.id, first.id);
  });

  test(
    'reports malformed stored history instead of hiding corruption',
    () async {
      await preferences.setString('harvest_calculation_history', '{bad json');

      expect(store.load(), throwsFormatException);
    },
  );

  test('clears all saved estimates', () async {
    await store.save(
      HarvestCalculation(
        id: 'estimate-1',
        produceWeightKg: 127,
        crateCapacityKg: 25,
        requiredCrates: 6,
        calculatedAt: DateTime.utc(2026, 12, 28),
      ),
    );

    await store.clear();

    expect(await store.load(), isEmpty);
  });
}
