import 'package:flutter_test/flutter_test.dart';

import 'package:harvest_crate_estimator/core/utils/crate_calculator.dart';

void main() {
  group('calculateRequiredCrates', () {
    test('rounds a partial crate up', () {
      expect(
        calculateRequiredCrates(produceWeightKg: 127, crateCapacityKg: 25),
        6,
      );
    });

    test('keeps exact capacity multiples unchanged', () {
      expect(
        calculateRequiredCrates(produceWeightKg: 125, crateCapacityKg: 25),
        5,
      );
    });

    test('requires at least one crate for a partial load', () {
      expect(
        calculateRequiredCrates(produceWeightKg: 2, crateCapacityKg: 25),
        1,
      );
    });

    test('rejects non-positive or non-finite inputs', () {
      expect(
        () => calculateRequiredCrates(produceWeightKg: 0, crateCapacityKg: 25),
        throwsArgumentError,
      );
      expect(
        () => calculateRequiredCrates(
          produceWeightKg: 10,
          crateCapacityKg: double.infinity,
        ),
        throwsArgumentError,
      );
    });

    test('rejects a crate count that overflows numeric precision', () {
      expect(
        () => calculateRequiredCrates(
          produceWeightKg: 1e308,
          crateCapacityKg: 1e-308,
        ),
        throwsArgumentError,
      );
    });
  });
}
