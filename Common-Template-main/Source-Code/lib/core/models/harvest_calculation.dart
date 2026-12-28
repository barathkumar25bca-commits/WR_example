class HarvestCalculation {
  const HarvestCalculation({
    required this.id,
    required this.produceWeightKg,
    required this.crateCapacityKg,
    required this.requiredCrates,
    required this.calculatedAt,
  });

  final String id;
  final double produceWeightKg;
  final double crateCapacityKg;
  final int requiredCrates;
  final DateTime calculatedAt;

  Map<String, Object> toJson() => {
    'id': id,
    'produceWeightKg': produceWeightKg,
    'crateCapacityKg': crateCapacityKg,
    'requiredCrates': requiredCrates,
    'calculatedAt': calculatedAt.toIso8601String(),
  };

  factory HarvestCalculation.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final produceWeightKg = json['produceWeightKg'];
    final crateCapacityKg = json['crateCapacityKg'];
    final requiredCrates = json['requiredCrates'];
    final calculatedAt = json['calculatedAt'];

    if (id is! String ||
        id.isEmpty ||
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
      produceWeightKg: produceWeightKg.toDouble(),
      crateCapacityKg: crateCapacityKg.toDouble(),
      requiredCrates: requiredCrates,
      calculatedAt: parsedDate,
    );
  }
}
