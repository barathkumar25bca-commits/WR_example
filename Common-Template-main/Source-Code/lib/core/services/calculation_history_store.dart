import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/harvest_calculation.dart';

class CalculationHistoryStore {
  CalculationHistoryStore(this._preferences);

  static const _storageKey = 'harvest_calculation_history';

  final SharedPreferences _preferences;

  static Future<CalculationHistoryStore> create() async {
    return CalculationHistoryStore(await SharedPreferences.getInstance());
  }

  Future<List<HarvestCalculation>> load() async {
    final storedJson = _preferences.getString(_storageKey);
    if (storedJson == null) {
      return [];
    }

    final decoded = jsonDecode(storedJson);
    if (decoded is! List) {
      throw const FormatException('Calculation history must be a list.');
    }

    return decoded
        .map(
          (entry) => HarvestCalculation.fromJson(
            Map<String, dynamic>.from(entry as Map),
          ),
        )
        .toList();
  }

  Future<void> save(HarvestCalculation calculation) async {
    final history = await load();
    final updatedHistory = [
      calculation,
      ...history.where((entry) => entry.id != calculation.id),
    ];
    await _write(updatedHistory);
  }

  Future<void> delete(String id) async {
    final history = await load();
    await _write(history.where((entry) => entry.id != id).toList());
  }

  Future<void> clear() async {
    await _write([]);
  }

  Future<void> _write(List<HarvestCalculation> history) async {
    final saved = await _preferences.setString(
      _storageKey,
      jsonEncode(history.map((entry) => entry.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('Could not save calculation history.');
    }
  }
}
