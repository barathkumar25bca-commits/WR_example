int calculateRequiredCrates({
  required double produceWeightKg,
  required double crateCapacityKg,
}) {
  if (!produceWeightKg.isFinite || produceWeightKg <= 0) {
    throw ArgumentError.value(
      produceWeightKg,
      'produceWeightKg',
      'Must be a finite value greater than zero.',
    );
  }
  if (!crateCapacityKg.isFinite || crateCapacityKg <= 0) {
    throw ArgumentError.value(
      crateCapacityKg,
      'crateCapacityKg',
      'Must be a finite value greater than zero.',
    );
  }

  final crateCount = produceWeightKg / crateCapacityKg;
  if (!crateCount.isFinite) {
    throw ArgumentError('The crate count is too large to calculate.');
  }

  return crateCount.ceil();
}
