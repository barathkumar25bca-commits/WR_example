import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/models/harvest_calculation.dart';
import 'core/services/calculation_history_store.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/crate_calculator.dart';

class HarvestCrateEstimatorApp extends StatefulWidget {
  const HarvestCrateEstimatorApp({super.key});

  @override
  State<HarvestCrateEstimatorApp> createState() =>
      _HarvestCrateEstimatorAppState();
}

class _HarvestCrateEstimatorAppState extends State<HarvestCrateEstimatorApp> {
  static const _themePreferenceKey = 'harvest_theme_mode';

  ThemeMode _themeMode = ThemeMode.system;
  String? _themeError;

  @override
  void initState() {
    super.initState();
    _loadThemePreference();
  }

  Future<void> _loadThemePreference() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final storedMode = preferences.getString(_themePreferenceKey);
      if (storedMode == null) {
        return;
      }

      ThemeMode? savedThemeMode;
      for (final mode in ThemeMode.values) {
        if (mode.name == storedMode) {
          savedThemeMode = mode;
          break;
        }
      }
      if (savedThemeMode == null) {
        throw FormatException('Unknown saved theme mode: $storedMode');
      }

      if (mounted) {
        setState(() {
          _themeMode = savedThemeMode!;
          _themeError = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _themeError = 'Could not load the saved theme preference: $error';
        });
      }
    }
  }

  void _changeThemeMode(ThemeMode mode) {
    setState(() {
      _themeMode = mode;
      _themeError = null;
    });
    unawaited(_saveThemeMode(mode));
  }

  Future<void> _saveThemeMode(ThemeMode mode) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(_themePreferenceKey, mode.name);
      if (!saved) {
        throw StateError('The theme preference was not saved.');
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _themeError = 'Could not save the theme preference: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Harvest Crate Estimator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      home: HarvestHomeShell(
        themeMode: _themeMode,
        themeError: _themeError,
        onThemeModeChanged: _changeThemeMode,
      ),
    );
  }
}

class HarvestHomeShell extends StatefulWidget {
  const HarvestHomeShell({
    super.key,
    required this.themeMode,
    required this.themeError,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final String? themeError;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<HarvestHomeShell> createState() => _HarvestHomeShellState();
}

class _HarvestHomeShellState extends State<HarvestHomeShell> {
  int _selectedIndex = 0;
  late final Future<CalculationHistoryStore> _historyStore =
      CalculationHistoryStore.create();
  List<HarvestCalculation> _history = [];
  bool _isLoadingHistory = true;
  String? _historyError;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    if (mounted) {
      setState(() {
        _isLoadingHistory = true;
        _historyError = null;
      });
    }
    try {
      final history = await (await _historyStore).load();
      if (!mounted) {
        return;
      }
      setState(() {
        _history = history;
        _isLoadingHistory = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _historyError = error.toString();
        _isLoadingHistory = false;
      });
    }
  }

  void _saveCalculation(HarvestCalculation calculation) {
    unawaited(_persistCalculation(calculation));
  }

  Future<void> _persistCalculation(HarvestCalculation calculation) async {
    try {
      await (await _historyStore).save(calculation);
      if (!mounted) {
        return;
      }
      setState(() {
        _history = [
          calculation,
          ..._history.where((entry) => entry.id != calculation.id),
        ];
      });
    } catch (error) {
      _showStorageError('save this estimate', error);
    }
  }

  Future<void> _deleteCalculation(String id) async {
    try {
      await (await _historyStore).delete(id);
      if (!mounted) {
        return;
      }
      setState(() {
        _history.removeWhere((entry) => entry.id == id);
      });
    } catch (error) {
      _showStorageError('delete this estimate', error);
    }
  }

  void _showStorageError(String action, Object error) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Could not $action: $error')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                _EstimatorPage(onCalculated: _saveCalculation),
                _HistoryPage(
                  calculations: _history,
                  isLoading: _isLoadingHistory,
                  error: _historyError,
                  onDelete: _deleteCalculation,
                  onRetry: _loadHistory,
                ),
                _SettingsPage(
                  themeMode: widget.themeMode,
                  error: widget.themeError,
                  onThemeModeChanged: widget.onThemeModeChanged,
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.calculate_outlined),
            selectedIcon: Icon(Icons.calculate),
            label: 'Estimator',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_outlined),
            selectedIcon: Icon(Icons.history),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _EstimatorPage extends StatefulWidget {
  const _EstimatorPage({required this.onCalculated});

  final ValueChanged<HarvestCalculation> onCalculated;

  @override
  State<_EstimatorPage> createState() => _EstimatorPageState();
}

class _EstimatorPageState extends State<_EstimatorPage> {
  final _formKey = GlobalKey<FormState>();
  final _produceWeightController = TextEditingController();
  final _crateCapacityController = TextEditingController();
  int? _requiredCrates;
  double? _calculatedWeight;
  double? _calculatedCapacity;
  String? _calculationError;

  @override
  void dispose() {
    _produceWeightController.dispose();
    _crateCapacityController.dispose();
    super.dispose();
  }

  String? _validateWeight(String? value, String label) {
    final trimmedValue = value?.trim() ?? '';
    if (trimmedValue.isEmpty) {
      return 'Enter $label.';
    }

    final parsedValue = double.tryParse(trimmedValue);
    if (parsedValue == null || !parsedValue.isFinite || parsedValue <= 0) {
      return 'Use a number greater than 0.';
    }
    return null;
  }

  void _calculate() {
    if (!_formKey.currentState!.validate()) {
      setState(() {
        _requiredCrates = null;
        _calculatedWeight = null;
        _calculatedCapacity = null;
        _calculationError = null;
      });
      return;
    }

    final weight = double.parse(_produceWeightController.text.trim());
    final capacity = double.parse(_crateCapacityController.text.trim());
    final calculatedAt = DateTime.now();
    late final int requiredCrates;
    try {
      requiredCrates = calculateRequiredCrates(
        produceWeightKg: weight,
        crateCapacityKg: capacity,
      );
    } on ArgumentError {
      setState(() {
        _requiredCrates = null;
        _calculatedWeight = null;
        _calculatedCapacity = null;
        _calculationError = 'The crate count is too large for these values. Check the units and try again.';
      });
      return;
    }
    setState(() {
      _requiredCrates = requiredCrates;
      _calculatedWeight = weight;
      _calculatedCapacity = capacity;
      _calculationError = null;
    });
    widget.onCalculated(
      HarvestCalculation(
        id: calculatedAt.microsecondsSinceEpoch.toString(),
        produceWeightKg: weight,
        crateCapacityKg: capacity,
        requiredCrates: requiredCrates,
        calculatedAt: calculatedAt,
      ),
    );
  }

  void _clearResult() {
    if (_requiredCrates != null) {
      setState(() {
        _requiredCrates = null;
        _calculatedWeight = null;
        _calculatedCapacity = null;
        _calculationError = null;
      });
    }
  }

  String _formatWeight(double weight) {
    return weight == weight.roundToDouble()
        ? weight.toInt().toString()
        : weight.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                  child: const Icon(Icons.agriculture_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Harvest Crate Estimator',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            Text(
              'Plan your harvest',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Get your crates ready before the picking starts.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Harvest details',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enter both amounts in kilograms.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      key: const Key('produce-weight'),
                      controller: _produceWeightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Expected harvest weight',
                        hintText: 'e.g. 127',
                        suffixText: 'kg',
                        prefixIcon: Icon(Icons.scale_outlined),
                      ),
                      validator: (value) =>
                          _validateWeight(value, 'the expected harvest weight'),
                      onChanged: (_) => _clearResult(),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('crate-capacity'),
                      controller: _crateCapacityController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: 'Crate capacity',
                        hintText: 'e.g. 25',
                        suffixText: 'kg',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                      ),
                      validator: (value) =>
                          _validateWeight(value, 'a crate capacity'),
                      onChanged: (_) => _clearResult(),
                      onFieldSubmitted: (_) => _calculate(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: _calculate,
                        icon: const Icon(Icons.calculate_outlined),
                        label: const Text('Calculate'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.secondaryContainer.withValues(
                  alpha: 0.55,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline,
                    size: 20,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'We round up partial crates so you have enough.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_calculationError != null) ...[
              const SizedBox(height: 12),
              Text(
                _calculationError!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
            if (_requiredCrates case final requiredCrates?) ...[
              const SizedBox(height: 24),
              _ResultCard(
                requiredCrates: requiredCrates,
                produceWeightKg: _calculatedWeight!,
                crateCapacityKg: _calculatedCapacity!,
                formatWeight: _formatWeight,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoryPage extends StatelessWidget {
  const _HistoryPage({
    required this.calculations,
    required this.isLoading,
    required this.error,
    required this.onDelete,
    required this.onRetry,
  });

  final List<HarvestCalculation> calculations;
  final bool isLoading;
  final String? error;
  final ValueChanged<String> onDelete;
  final VoidCallback onRetry;

  String _formatDate(DateTime dateTime) {
    final localDate = dateTime.toLocal();
    final month = localDate.month.toString().padLeft(2, '0');
    final day = localDate.day.toString().padLeft(2, '0');
    return '$month/$day/${localDate.year}';
  }

  String _formatWeight(double weight) {
    return weight == weight.roundToDouble()
        ? weight.toInt().toString()
        : weight.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      children: [
        Text(
          'HARVEST CRATE ESTIMATOR',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 32),
        Text('Your estimates', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'Recent calculations saved on this device.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        if (isLoading)
          const Center(child: CircularProgressIndicator())
        else if (error != null)
          _HistoryMessage(
            message: 'Could not load your saved estimates.',
            details: error!,
            actionLabel: 'Try again',
            onAction: onRetry,
          )
        else if (calculations.isEmpty)
          _HistoryMessage(
            message: 'No estimates yet',
            details: 'Calculate a harvest estimate and it will be saved here.',
          )
        else
          for (final calculation in calculations)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                  child: Text('${calculation.requiredCrates}'),
                ),
                title: Text(
                  '${calculation.requiredCrates} '
                  '${calculation.requiredCrates == 1 ? 'crate' : 'crates'}',
                ),
                subtitle: Text(
                  '${_formatWeight(calculation.produceWeightKg)} kg produce · '
                  '${_formatWeight(calculation.crateCapacityKg)} kg capacity\n'
                  '${_formatDate(calculation.calculatedAt)}',
                ),
                isThreeLine: true,
                trailing: IconButton(
                  tooltip: 'Delete estimate',
                  onPressed: () => onDelete(calculation.id),
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            ),
      ],
    );
  }
}

class _HistoryMessage extends StatelessWidget {
  const _HistoryMessage({
    required this.message,
    required this.details,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String details;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(details),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.requiredCrates,
    required this.produceWeightKg,
    required this.crateCapacityKg,
    required this.formatWeight,
  });

  final int requiredCrates;
  final double produceWeightKg;
  final double crateCapacityKg;
  final String Function(double) formatWeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              color: theme.colorScheme.onPrimaryContainer,
              size: 32,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$requiredCrates',
                    style: theme.textTheme.displaySmall?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    requiredCrates == 1 ? 'crate required' : 'crates required',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${formatWeight(produceWeightKg)} kg of produce ÷ '
                    '${formatWeight(crateCapacityKg)} kg per crate, rounded up.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({
    required this.themeMode,
    required this.error,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final String? error;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      children: [
        Text(
          'HARVEST CRATE ESTIMATOR',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.primary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 32),
        Text('Settings', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'Choose how the app looks on this device.',
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 28),
        Text('Appearance', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(
              value: ThemeMode.system,
              icon: Icon(Icons.brightness_auto_outlined),
              label: Text('System'),
            ),
            ButtonSegment(
              value: ThemeMode.light,
              icon: Icon(Icons.light_mode_outlined),
              label: Text('Light'),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              icon: Icon(Icons.dark_mode_outlined),
              label: Text('Dark'),
            ),
          ],
          selected: {themeMode},
          onSelectionChanged: (selection) {
            if (selection.isNotEmpty) {
              onThemeModeChanged(selection.first);
            }
          },
        ),
        if (error != null) ...[
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
