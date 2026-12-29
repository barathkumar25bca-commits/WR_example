class HarvestCalculation {
  const HarvestCalculation({
    required this.id,
    this.produce = 'Produce',
    required this.produceWeightKg,
    required this.crateCapacityKg,
    required this.requiredCrates,
    required this.calculatedAt,
  });

  final String id;
  final String produce;
  final double produceWeightKg;
  final double crateCapacityKg;
  final int requiredCrates;
  final DateTime calculatedAt;

  double get totalCapacityKg => requiredCrates * crateCapacityKg;

  double get spareCapacityKg {
    final spare = totalCapacityKg - produceWeightKg;
    final tolerance =
        (totalCapacityKg > produceWeightKg
            ? totalCapacityKg
            : produceWeightKg) *
        2.220446049250313e-16 *
        4;
    return spare <= tolerance ? 0 : spare;
  }

  Map<String, Object> toJson() => {
    'id': id,
    'produce': produce,
    'produceWeightKg': produceWeightKg,
    'crateCapacityKg': crateCapacityKg,
    'requiredCrates': requiredCrates,
    'calculatedAt': calculatedAt.toIso8601String(),
  };

  factory HarvestCalculation.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final produce = json['produce'] ?? 'Produce';
    final produceWeightKg = json['produceWeightKg'];
    final crateCapacityKg = json['crateCapacityKg'];
    final requiredCrates = json['requiredCrates'];
    final calculatedAt = json['calculatedAt'];

    if (id is! String ||
        id.isEmpty ||
        produce is! String ||
        produce.isEmpty ||
        produceWeightKg is! num ||
        crateCapacityKg is! num ||
        requiredCrates is! int ||
        calculatedAt is! String) {
      throw const FormatException('Invalid harvest calculation data.');
    }

    final parsedDate = DateTime.tryParse(calculatedAt);
    if (parsedDate == null) {
      throw const FormatException('Invalid harvest calculation date.');
    }

    return HarvestCalculation(
      id: id,
      produce: produce,
      produceWeightKg: produceWeightKg.toDouble(),
      crateCapacityKg: crateCapacityKg.toDouble(),
      requiredCrates: requiredCrates,
      calculatedAt: parsedDate,
    );
  }
}
