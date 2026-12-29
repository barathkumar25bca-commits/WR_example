import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart' as pdf;
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/models/harvest_calculation.dart';
import 'core/services/calculation_history_store.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/crate_calculator.dart';

class HarvestCrateEstimatorApp extends StatelessWidget {
  const HarvestCrateEstimatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Harvest Crate Estimator',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const _HarvestAppShell(),
    );
  }
}

class _HarvestAppShell extends StatefulWidget {
  const _HarvestAppShell();

  @override
  State<_HarvestAppShell> createState() => _HarvestAppShellState();
}

class _HarvestAppShellState extends State<_HarvestAppShell> {
  static const _confirmDeleteKey = 'harvest_confirm_delete';

  final _calculatorKey = GlobalKey<_CalculatorPageState>();
  late final Future<CalculationHistoryStore> _store =
      CalculationHistoryStore.create();
  int _selectedIndex = 0;
  List<HarvestCalculation> _history = [];
  bool _isLoading = true;
  bool _confirmIndividualDelete = true;
  String? _historyError;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _loadHistory();
  }

  Future<void> _loadPreferences() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _confirmIndividualDelete =
            preferences.getBool(_confirmDeleteKey) ?? true;
      });
    } catch (error) {
      _showMessage('Could not load the deletion preference: $error');
    }
  }

  Future<void> _saveDeletePreference(bool value) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setBool(_confirmDeleteKey, value);
      if (!saved) {
        throw StateError('The deletion preference was not saved.');
      }
      if (!mounted) return;
      setState(() => _confirmIndividualDelete = value);
    } catch (error) {
      _showMessage('Could not save the deletion preference: $error');
    }
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _historyError = null;
    });
    try {
      final history = await (await _store).load();
      if (!mounted) return;
      setState(() {
        _history = _sortHistory(history);
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _historyError = error.toString();
        _isLoading = false;
      });
    }
  }

  List<HarvestCalculation> _sortHistory(List<HarvestCalculation> history) {
    return [...history]
      ..sort((a, b) => b.calculatedAt.compareTo(a.calculatedAt));
  }

  Future<void> _saveCalculation(HarvestCalculation calculation) async {
    await (await _store).save(calculation);
    if (!mounted) return;
    setState(() {
      _history = _sortHistory([
        calculation,
        ..._history.where((item) => item.id != calculation.id),
      ]);
    });
  }

  Future<void> _deleteCalculation(String id) async {
    try {
      await (await _store).delete(id);
      if (!mounted) return;
      setState(() {
        _history.removeWhere((item) => item.id == id);
      });
    } catch (error) {
      _showMessage('Could not delete this calculation: $error');
    }
  }

  Future<void> _clearHistory() async {
    try {
      await (await _store).clear();
      if (!mounted) return;
      setState(() => _history = []);
      _showMessage('All calculation history has been cleared.');
    } catch (error) {
      _showMessage('Could not clear calculation history: $error');
    }
  }

  void _editCalculation(HarvestCalculation calculation) {
    _calculatorKey.currentState?.loadCalculation(calculation);
    _navigateTo(1);
  }

  void _navigateTo(int index) {
    setState(() => _selectedIndex = index);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.paper,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(selectedIndex: _selectedIndex, onNavigate: _navigateTo),
            Expanded(
              child: IndexedStack(
                index: _selectedIndex,
                children: [
                  _HomePage(
                    history: _history,
                    isLoading: _isLoading,
                    error: _historyError,
                    onRetry: _loadHistory,
                    onNavigate: _navigateTo,
                  ),
                  _CalculatorPage(
                    key: _calculatorKey,
                    onSave: _saveCalculation,
                    onPrintError: _showMessage,
                  ),
                  _HistoryPage(
                    history: _history,
                    isLoading: _isLoading,
                    error: _historyError,
                    confirmIndividualDelete: _confirmIndividualDelete,
                    onRetry: _loadHistory,
                    onEdit: _editCalculation,
                    onDelete: _deleteCalculation,
                    onClear: _clearHistory,
                  ),
                  _ReportsPage(
                    history: _history,
                    isLoading: _isLoading,
                    error: _historyError,
                    onRetry: _loadHistory,
                    onExportError: _showMessage,
                  ),
                  _SettingsPage(
                    confirmIndividualDelete: _confirmIndividualDelete,
                    onPreferenceChanged: _saveDeletePreference,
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

class _TopBar extends StatelessWidget {
  const _TopBar({required this.selectedIndex, required this.onNavigate});

  final int selectedIndex;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width > 760;
    final content = wide
        ? Row(
            children: [
              const _Brand(),
              const SizedBox(width: 16),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _NavigationLinks(
                    selectedIndex: selectedIndex,
                    onNavigate: onNavigate,
                    compact: false,
                  ),
                ),
              ),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _Brand(),
              const SizedBox(height: 12),
              _NavigationLinks(
                selectedIndex: selectedIndex,
                onNavigate: onNavigate,
                compact: true,
              ),
            ],
          );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xF7FFFFFF),
        border: Border(bottom: BorderSide(color: Color(0x1420352B))),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: width <= 560 ? 13 : 24,
              vertical: wide ? 17 : 13,
            ),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 560;
    return InkWell(
      key: const Key('home-brand'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => _navigate(context, 0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 38 : 42,
            height: compact ? 38 : 42,
            decoration: BoxDecoration(
              color: AppTheme.green,
              borderRadius: BorderRadius.circular(compact ? 12 : 14),
            ),
            child: const CustomPaint(painter: _BrandMarkPainter()),
          ),
          SizedBox(width: compact ? 9 : 11),
          SizedBox(
            width: 220,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Harvest Crate Estimator',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.ink,
                    fontSize: compact ? 13 : 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'FIELD PLANNING TOOL',
                  style: TextStyle(
                    color: AppTheme.muted,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandMarkPainter extends CustomPainter {
  const _BrandMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final crate = Path()
      ..moveTo(4, 13.5)
      ..lineTo(20, 13.5)
      ..lineTo(18.4, 20.5)
      ..lineTo(5.6, 20.5)
      ..close()
      ..moveTo(6, 13.5)
      ..lineTo(8.5, 8)
      ..lineTo(15.5, 8)
      ..lineTo(18, 13.5)
      ..moveTo(8, 16.5)
      ..lineTo(16, 16.5)
      ..moveTo(9, 10.5)
      ..lineTo(15, 10.5);
    final sprout = Path()
      ..moveTo(12, 8)
      ..lineTo(12, 4)
      ..moveTo(12, 6)
      ..cubicTo(9.4, 6.1, 8, 4.8, 7.9, 2.9)
      ..cubicTo(10.2, 2.8, 12, 4, 12, 6)
      ..moveTo(12, 6)
      ..cubicTo(12.1, 3.9, 13.4, 2.6, 15.4, 2.3)
      ..cubicTo(15.5, 4.5, 14.3, 6, 12, 6);
    canvas
      ..drawPath(crate, stroke)
      ..drawPath(sprout, stroke)
      ..restore();
  }

  @override
  bool shouldRepaint(covariant _BrandMarkPainter oldDelegate) => false;
}

class _NavigationLinks extends StatelessWidget {
  const _NavigationLinks({
    required this.selectedIndex,
    required this.onNavigate,
    required this.compact,
  });

  final int selectedIndex;
  final ValueChanged<int> onNavigate;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final labels = [
      'Home',
      'Crate Calculator',
      'History',
      'Reports',
      'Settings',
    ];
    final links = <Widget>[
      for (var index = 0; index < labels.length; index++)
        _NavigationLink(
          label: labels[index],
          selected: selectedIndex == index,
          onTap: () => onNavigate(index),
        ),
      _StartPlanningButton(onTap: () => onNavigate(1)),
    ];
    if (compact) {
      return Wrap(
        spacing: 14,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: links,
      );
    }
    return Wrap(
      spacing: 18,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: links,
    );
  }
}

class _NavigationLink extends StatelessWidget {
  const _NavigationLink({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final navigationKey =
        'navigation-${label.toLowerCase().replaceAll(' ', '-')}';
    return TextButton(
      key: Key(navigationKey),
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: selected ? AppTheme.green : const Color(0xFF647568),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: TextStyle(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
          decoration: selected ? TextDecoration.underline : null,
          decorationColor: const Color(0xFF9DAF78),
          decorationThickness: 1.5,
        ),
      ),
      child: Text(label),
    );
  }
}

class _StartPlanningButton extends StatelessWidget {
  const _StartPlanningButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      key: const Key('start-planning'),
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 37),
        padding: const EdgeInsets.symmetric(horizontal: 13),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
      ),
      child: const Text('Start planning  →'),
    );
  }
}

void _navigate(BuildContext context, int index) {
  context.findAncestorStateOfType<_HarvestAppShellState>()?._navigateTo(index);
}

class _PageScroll extends StatelessWidget {
  const _PageScroll({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        key: const Key('page-scroll'),
        padding: EdgeInsets.fromLTRB(
          width <= 560 ? 13 : 24,
          width <= 760 ? 19 : 25,
          width <= 560 ? 13 : 24,
          28,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [child, const SizedBox(height: 25), const _Footer()],
            ),
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 760;
    final textStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: const Color(0xFF89948A), fontSize: 9);
    final items = [
      RichText(
        text: TextSpan(
          style: textStyle,
          children: const [
            TextSpan(
              text: 'Harvest Crate Estimator',
              style: TextStyle(
                color: Color(0xFF68796A),
                fontWeight: FontWeight.w700,
              ),
            ),
            TextSpan(text: ' · Thoughtful planning for a fuller harvest.'),
          ],
        ),
      ),
      Text('All amounts are shown in kilograms.', style: textStyle),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 17, 2, 0),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [items[0], const SizedBox(height: 7), items[1]],
            )
          : Row(
              children: [
                Expanded(child: items[0]),
                const SizedBox(width: 15),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: items[1],
                  ),
                ),
              ],
            ),
    );
  }
}

class _PageIntro extends StatelessWidget {
  const _PageIntro({
    required this.eyebrow,
    required this.title,
    required this.description,
  });

  final String eyebrow;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 560;
    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Eyebrow(eyebrow),
        Text(
          title,
          style: TextStyle(
            color: AppTheme.ink,
            fontFamily: 'serif',
            fontSize: compact ? 29 : 34,
            height: 1.08,
            fontWeight: FontWeight.w500,
            letterSpacing: -0.9,
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 17, top: 4),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading,
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(description, style: _bodyStyle),
                ],
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: heading),
                if (description.isNotEmpty)
                  SizedBox(
                    width: 380,
                    child: Text(description, style: _bodyStyle),
                  ),
              ],
            ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: Color(0xFF64804F),
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.65,
        ),
      ),
    );
  }
}

const _bodyStyle = TextStyle(color: AppTheme.muted, fontSize: 12, height: 1.6);

class _SurfacePanel extends StatelessWidget {
  const _SurfacePanel({
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x17284232)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1420352B),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _HomePage extends StatelessWidget {
  const _HomePage({
    required this.history,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.onNavigate,
  });

  final List<HarvestCalculation> history;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _HomeHero(onNavigate: onNavigate),
          const SizedBox(height: 28),
          _DashboardOverview(
            history: history,
            isLoading: isLoading,
            error: error,
            onRetry: onRetry,
          ),
        ],
      ),
    );
  }
}

class _HomeHero extends StatelessWidget {
  const _HomeHero({required this.onNavigate});

  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 560;
    final heroCopy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Eyebrow('Welcome to Harvest Crate Estimator'),
        RichText(
          key: const Key('home-hero-title'),
          text: TextSpan(
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'serif',
              fontSize: wide ? 51 : 40,
              height: 1.04,
              fontWeight: FontWeight.w500,
              letterSpacing: -1.5,
            ),
            children: const [
              TextSpan(text: 'Get ready for a '),
              TextSpan(
                text: 'great harvest.',
                style: TextStyle(color: AppTheme.lime),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        const Text(
          "Estimate the crates you'll need from your expected harvest weight and crate capacity, so everything is ready before picking starts.",
          style: TextStyle(color: Color(0xFFD4E0D4), fontSize: 12, height: 1.7),
        ),
        const SizedBox(height: 19),
        Wrap(
          spacing: 17,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton(
              key: const Key('hero-estimate'),
              onPressed: () => onNavigate(1),
              style: FilledButton.styleFrom(
                foregroundColor: const Color(0xFF264B37),
                backgroundColor: const Color(0xFFEDF3DF),
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: const Text('Estimate my crates  →'),
            ),
            TextButton(
              onPressed: () => onNavigate(1),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFE0EAD9),
                textStyle: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                ),
              ),
              child: const Text('See how it works'),
            ),
          ],
        ),
      ],
    );
    return Container(
      padding: EdgeInsets.fromLTRB(wide ? 40 : 21, 27, wide ? 34 : 21, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1D4935), Color(0xFF2D6043), Color(0xFF4B7448)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2020352B),
            blurRadius: 35,
            offset: Offset(0, 15),
          ),
        ],
      ),
      child: wide
          ? Row(
              children: [
                Expanded(flex: 11, child: heroCopy),
                const SizedBox(width: 12),
                const Expanded(flex: 9, child: _HarvestIllustration()),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heroCopy, const _HarvestIllustration()],
            ),
    );
  }
}

class _HarvestIllustration extends StatelessWidget {
  const _HarvestIllustration();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: constraints.maxWidth > 360 ? 250 : 205,
        width: double.infinity,
        child: CustomPaint(painter: _HarvestIllustrationPainter()),
      ),
    );
  }
}

class _HarvestIllustrationPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 420, size.height / 300);
    final sun = Paint()..color = const Color(0xFFDCE8B3);
    canvas.drawCircle(const Offset(221, 145), 127, sun);
    canvas.drawCircle(
      const Offset(321, 65),
      22,
      Paint()..color = const Color(0xFFF2D38A),
    );

    final hill = Path()
      ..moveTo(34, 224)
      ..cubicTo(87, 181, 144, 160, 210, 161)
      ..cubicTo(273, 162, 334, 184, 387, 218)
      ..lineTo(387, 300)
      ..lineTo(34, 300)
      ..close();
    canvas.drawPath(hill, Paint()..color = const Color(0xFF739566));

    final crate = RRect.fromRectAndRadius(
      const Rect.fromLTWH(94, 158, 226, 116),
      const Radius.circular(13),
    );
    canvas.drawRRect(crate, Paint()..color = const Color(0xFFB97B47));
    final slatPaint = Paint()
      ..color = const Color(0xFF8E5C36)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    for (final y in [179.0, 207.0, 235.0, 262.0]) {
      canvas.drawLine(Offset(107, y), Offset(307, y), slatPaint);
    }
    final upright = Paint()
      ..color = const Color(0xFFD59A61)
      ..strokeWidth = 3;
    for (final x in [119.0, 163.0, 207.0, 251.0, 295.0]) {
      canvas.drawLine(Offset(x, 160), Offset(x, 273), upright);
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(91, 158, 232, 17),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFD59A61),
    );
    final fruitColors = [
      const Color(0xFFE9A64C),
      const Color(0xFFD87946),
      const Color(0xFFE8B252),
      const Color(0xFF7D9B58),
    ];
    const fruitPositions = [
      Offset(139, 147),
      Offset(183, 143),
      Offset(231, 145),
      Offset(273, 148),
    ];
    const fruitSizes = [23.0, 27.0, 23.0, 20.0];
    for (var i = 0; i < fruitColors.length; i++) {
      canvas.drawCircle(
        fruitPositions[i],
        fruitSizes[i],
        Paint()..color = fruitColors[i],
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(fruitPositions[i].dx, fruitPositions[i].dy - 23),
          width: 11,
          height: 19,
        ),
        Paint()..color = const Color(0xFF55794A),
      );
    }
    final glint = Paint()
      ..color = const Color(0xFFF0C48C)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(109, 159), const Offset(308, 159), glint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashboardOverview extends StatelessWidget {
  const _DashboardOverview({
    required this.history,
    required this.isLoading,
    required this.error,
    required this.onRetry,
  });

  final List<HarvestCalculation> history;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final weight = history.fold<double>(
      0,
      (sum, item) => sum + item.produceWeightKg,
    );
    final crates = history.fold<int>(
      0,
      (sum, item) => sum + item.requiredCrates,
    );
    final stats = [
      _DashboardMetric(
        label: 'Total calculations',
        value: _number(history.length),
        caption: 'All saved crop plans',
        icon: Icons.insert_drive_file_outlined,
      ),
      _DashboardMetric(
        label: 'Total harvest weight',
        value: '${_number(weight)} kg',
        caption: 'Across all calculations',
        icon: Icons.inventory_2_outlined,
      ),
      _DashboardMetric(
        label: 'Total crates estimated',
        value: _number(crates),
        caption: 'Across all crop plans',
        icon: Icons.scale_outlined,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth <= 560;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Eyebrow('Your farm at a glance'),
                      Text(
                        'Dashboard overview',
                        style: TextStyle(
                          color: AppTheme.ink,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!compact)
                  const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 14,
                        color: Color(0xFF72915A),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Saved on this device',
                        style: TextStyle(
                          color: Color(0xFF78867A),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 13),
        LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth <= 560;
            final gap = compact ? 9.0 : 13.0;
            final halfWidth = (constraints.maxWidth - gap) / 2;
            final thirdWidth = (constraints.maxWidth - 2 * gap) / 3;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < stats.length; i++)
                  SizedBox(
                    width: compact
                        ? (i == 2 ? constraints.maxWidth : halfWidth)
                        : thirdWidth,
                    child: _DashboardMetricCard(metric: stats[i]),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 17),
        _SurfacePanel(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Recent activity',
                style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Your five latest saved calculations.',
                style: TextStyle(color: AppTheme.muted, fontSize: 11),
              ),
              const SizedBox(height: 12),
              if (isLoading)
                const _MessagePanel(message: 'Loading recent activity…')
              else if (error != null)
                _MessagePanel(
                  message: 'Could not load recent activity.',
                  details: error,
                  actionLabel: 'Try again',
                  onAction: onRetry,
                )
              else if (history.isEmpty)
                const _MessagePanel(
                  message: 'Recent calculations will appear here after you save a crate plan.',
                )
              else
                for (final calculation in history.take(5))
                  _ActivityRow(calculation: calculation),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashboardMetric {
  const _DashboardMetric({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
}

class _DashboardMetricCard extends StatelessWidget {
  const _DashboardMetricCard({required this.metric});

  final _DashboardMetric metric;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 560;
    return Container(
      constraints: const BoxConstraints(minHeight: 102),
      padding: EdgeInsets.all(compact ? 12 : 17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0x17284232)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0B20352B),
            blurRadius: 26,
            offset: Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  metric.label,
                  style: const TextStyle(
                    color: Color(0xFF78867A),
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  metric.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF294B36),
                    fontFamily: 'serif',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  metric.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF8B968B), fontSize: 8),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: compact ? 34 : 41,
            height: compact ? 34 : 41,
            decoration: BoxDecoration(
              color: const Color(0xFFEEF4E8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(metric.icon, color: const Color(0xFF557A4D), size: 19),
          ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.calculation});

  final HarvestCalculation calculation;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 480;
    final title =
        '${calculation.produce} · ${_number(calculation.requiredCrates)} '
        '${calculation.requiredCrates == 1 ? 'crate' : 'crates'}';
    final details =
        '${_number(calculation.produceWeightKg)} kg · '
        '${_formatDate(calculation.calculatedAt)}';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFEDF0E9))),
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _activityTitleStyle),
                const SizedBox(height: 4),
                Text(details, style: _activityDetailsStyle),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: _activityTitleStyle),
                Text(details, style: _activityDetailsStyle),
              ],
            ),
    );
  }
}

const _activityTitleStyle = TextStyle(
  color: Color(0xFF395A40),
  fontSize: 10,
  fontWeight: FontWeight.w700,
);

const _activityDetailsStyle = TextStyle(color: Color(0xFF879287), fontSize: 10);

class _MessagePanel extends StatelessWidget {
  const _MessagePanel({
    required this.message,
    this.details,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? details;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted, fontSize: 11),
          ),
          if (details != null) ...[
            const SizedBox(height: 5),
            Text(
              details!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.muted, fontSize: 10),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 7),
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class _CalculatorPage extends StatefulWidget {
  const _CalculatorPage({
    super.key,
    required this.onSave,
    required this.onPrintError,
  });

  final Future<void> Function(HarvestCalculation) onSave;
  final ValueChanged<String> onPrintError;

  @override
  State<_CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<_CalculatorPage> {
  static const _produceTypes = [
    'Tomato',
    'Potato',
    'Onion',
    'Carrot',
    'Cabbage',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _otherProduceController = TextEditingController();
  final _weightController = TextEditingController();
  final _capacityController = TextEditingController();
  String _produceType = '';
  String? _editingId;
  HarvestCalculation? _result;
  String? _formError;
  bool _isSaving = false;

  @override
  void dispose() {
    _otherProduceController.dispose();
    _weightController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  void loadCalculation(HarvestCalculation calculation) {
    const commonTypes = ['Tomato', 'Potato', 'Onion', 'Carrot', 'Cabbage'];
    setState(() {
      _editingId = calculation.id;
      _produceType = commonTypes.contains(calculation.produce)
          ? calculation.produce
          : 'Other';
      _otherProduceController.text = commonTypes.contains(calculation.produce)
          ? ''
          : calculation.produce;
      _weightController.text = _number(calculation.produceWeightKg);
      _capacityController.text = _number(calculation.crateCapacityKg);
      _result = calculation;
      _formError = null;
    });
  }

  String? _validatePositive(String? value, String label) {
    final parsed = double.tryParse(value?.trim() ?? '');
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return '$label must be greater than zero.';
    }
    return null;
  }

  Future<void> _calculate() async {
    if (!_formKey.currentState!.validate()) return;
    final produce = _produceType == 'Other'
        ? _otherProduceController.text.trim()
        : _produceType;
    if (produce.isEmpty || produce.length > 80) {
      setState(() {
        _formError = 'Enter a valid produce name (up to 80 characters).';
      });
      return;
    }

    final weight = double.parse(_weightController.text.trim());
    final capacity = double.parse(_capacityController.text.trim());
    late final int requiredCrates;
    try {
      requiredCrates = calculateRequiredCrates(
        produceWeightKg: weight,
        crateCapacityKg: capacity,
      );
      final totalCapacity = requiredCrates * capacity;
      if (requiredCrates > 9007199254740991 || !totalCapacity.isFinite) {
        throw ArgumentError('The total crate capacity is too large.');
      }
    } on ArgumentError {
      setState(() {
        _formError = 'These values produce a crate count that is too large. Check the amounts and try again.';
      });
      return;
    }

    final calculatedAt = DateTime.now();
    final calculation = HarvestCalculation(
      id: _editingId ?? calculatedAt.microsecondsSinceEpoch.toString(),
      produce: produce,
      produceWeightKg: weight,
      crateCapacityKg: capacity,
      requiredCrates: requiredCrates,
      calculatedAt: calculatedAt,
    );
    setState(() {
      _result = calculation;
      _formError = null;
      _isSaving = true;
    });
    try {
      await widget.onSave(calculation);
      if (!mounted) return;
      setState(() {
        _editingId = null;
        _isSaving = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _formError = 'Could not save this calculation: $error';
      });
    }
  }

  void _reset() {
    _formKey.currentState?.reset();
    setState(() {
      _produceType = '';
      _editingId = null;
      _result = null;
      _formError = null;
      _otherProduceController.clear();
      _weightController.clear();
      _capacityController.clear();
    });
  }

  void _tryExample() {
    setState(() {
      _produceType = 'Tomato';
      _otherProduceController.clear();
      _weightController.text = '127';
      _capacityController.text = '25';
      _formError = null;
      _editingId = null;
    });
  }

  Future<void> _printEstimate(HarvestCalculation calculation) async {
    try {
      await Printing.layoutPdf(
        onLayout: (pageFormat) async {
          final document = pw.Document();
          document.addPage(
            pw.Page(
              pageFormat: pageFormat,
              build: (context) => pw.Padding(
                padding: const pw.EdgeInsets.all(32),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Harvest Crate Estimator',
                      style: pw.TextStyle(
                        fontSize: 12,
                        color: pdf.PdfColor.fromHex('#64804F'),
                      ),
                    ),
                    pw.SizedBox(height: 18),
                    pw.Text(
                      '${_number(calculation.requiredCrates)} '
                      '${calculation.requiredCrates == 1 ? 'crate' : 'crates'} needed',
                      style: pw.TextStyle(
                        fontSize: 28,
                        fontWeight: pw.FontWeight.bold,
                        color: pdf.PdfColor.fromHex('#24513B'),
                      ),
                    ),
                    pw.SizedBox(height: 12),
                    pw.Text(calculation.produce),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      '${_number(calculation.produceWeightKg)} kg harvest · '
                      '${_number(calculation.crateCapacityKg)} kg per crate',
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Total crate capacity: '
                      '${_number(calculation.totalCapacityKg)} kg',
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      calculation.spareCapacityKg > 0
                          ? '${_number(calculation.spareCapacityKg)} kg spare capacity'
                          : 'Every crate is filled to capacity.',
                    ),
                    pw.SizedBox(height: 20),
                    pw.Text(_formatDate(calculation.calculatedAt)),
                  ],
                ),
              ),
            ),
          );
          return document.save();
        },
      );
    } catch (error) {
      widget.onPrintError('Could not print this estimate: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 760;
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PageIntro(
            eyebrow: 'Plan it before pick day',
            title: 'Crate Calculator',
            description: 'Enter your expected harvest weight and crate capacity to see how many crates to have ready.',
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final formPanel = _CalculatorFormPanel(
                formKey: _formKey,
                produceType: _produceType,
                produceTypes: _produceTypes,
                otherProduceController: _otherProduceController,
                weightController: _weightController,
                capacityController: _capacityController,
                formError: _formError,
                isSaving: _isSaving,
                isEditing: _editingId != null,
                validatePositive: _validatePositive,
                onProduceChanged: (value) =>
                    setState(() => _produceType = value ?? ''),
                onCalculate: _calculate,
                onReset: _reset,
                onExample: _tryExample,
              );
              final resultPanel = _ResultPanel(
                calculation: _result,
                onPrint: _result == null
                    ? null
                    : () => _printEstimate(_result!),
              );
              if (wide && constraints.maxWidth > 760) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 112, child: formPanel),
                    const SizedBox(width: 17),
                    Expanded(flex: 88, child: resultPanel),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [formPanel, const SizedBox(height: 15), resultPanel],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CalculatorFormPanel extends StatelessWidget {
  const _CalculatorFormPanel({
    required this.formKey,
    required this.produceType,
    required this.produceTypes,
    required this.otherProduceController,
    required this.weightController,
    required this.capacityController,
    required this.formError,
    required this.isSaving,
    required this.isEditing,
    required this.validatePositive,
    required this.onProduceChanged,
    required this.onCalculate,
    required this.onReset,
    required this.onExample,
  });

  final GlobalKey<FormState> formKey;
  final String produceType;
  final List<String> produceTypes;
  final TextEditingController otherProduceController;
  final TextEditingController weightController;
  final TextEditingController capacityController;
  final String? formError;
  final bool isSaving;
  final bool isEditing;
  final String? Function(String?, String) validatePositive;
  final ValueChanged<String?> onProduceChanged;
  final VoidCallback onCalculate;
  final VoidCallback onReset;
  final VoidCallback onExample;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 480;
    return _SurfacePanel(
      padding: EdgeInsets.fromLTRB(
        compact ? 18 : 30,
        compact ? 22 : 28,
        compact ? 18 : 30,
        23,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Harvest details',
                      style: TextStyle(
                        color: AppTheme.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Enter both amounts in kilograms.',
                      style: TextStyle(color: AppTheme.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F4EC),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Text(
                  'METRIC · KG',
                  style: TextStyle(
                    color: Color(0xFF59714C),
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  key: ValueKey('produce-type-$produceType'),
                  initialValue: produceType,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Produce type',
                    hintText: 'Choose produce',
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Choose produce'),
                    ),
                    for (final produce in produceTypes)
                      DropdownMenuItem(value: produce, child: Text(produce)),
                  ],
                  onChanged: isSaving ? null : onProduceChanged,
                  validator: (value) => value == null || value.isEmpty
                      ? 'Choose a produce type.'
                      : null,
                ),
                const SizedBox(height: 5),
                const Text(
                  'Select the crop for this calculation.',
                  style: TextStyle(color: Color(0xFF8A958B), fontSize: 10),
                ),
                if (produceType == 'Other') ...[
                  const SizedBox(height: 15),
                  TextFormField(
                    key: const Key('other-produce'),
                    controller: otherProduceController,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Other produce name',
                      hintText: 'Enter produce name',
                      counterText: '',
                    ),
                    validator: (value) {
                      if (produceType == 'Other' &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Enter the name of the other produce.';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 15),
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth <= 480) {
                      return Column(
                        children: [
                          _WeightField(
                            controller: weightController,
                            label: 'Expected harvest weight',
                            help: 'Your total produce, before packing.',
                            validator: (value) =>
                                validatePositive(value, 'Harvest weight'),
                          ),
                          const SizedBox(height: 13),
                          _WeightField(
                            controller: capacityController,
                            label: 'Capacity per crate',
                            help: "Check the crate's rated capacity.",
                            validator: (value) =>
                                validatePositive(value, 'Crate capacity'),
                          ),
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _WeightField(
                            controller: weightController,
                            label: 'Expected harvest weight',
                            help: 'Your total produce, before packing.',
                            validator: (value) =>
                                validatePositive(value, 'Harvest weight'),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: _WeightField(
                            controller: capacityController,
                            label: 'Capacity per crate',
                            help: "Check the crate's rated capacity.",
                            validator: (value) =>
                                validatePositive(value, 'Crate capacity'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 19),
                if (compact)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _CalculateButton(
                        isSaving: isSaving,
                        isEditing: isEditing,
                        onPressed: onCalculate,
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 7,
                        children: [
                          TextButton(
                            onPressed: isSaving ? null : onReset,
                            child: const Text('Reset'),
                          ),
                          TextButton(
                            onPressed: isSaving ? null : onExample,
                            child: const Text('Try an example: 127 kg ÷ 25 kg'),
                          ),
                        ],
                      ),
                    ],
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _CalculateButton(
                        isSaving: isSaving,
                        isEditing: isEditing,
                        onPressed: onCalculate,
                      ),
                      OutlinedButton(
                        onPressed: isSaving ? null : onReset,
                        child: const Text('Reset'),
                      ),
                      TextButton(
                        onPressed: isSaving ? null : onExample,
                        child: const Text('Try an example: 127 kg ÷ 25 kg'),
                      ),
                    ],
                  ),
                if (formError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    formError!,
                    key: const Key('form-error'),
                    style: const TextStyle(
                      color: AppTheme.danger,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FBF5),
              border: Border.all(color: const Color(0xFFE8EFE2)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.eco_outlined, size: 16, color: Color(0xFF718C54)),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'We round up partial crates, so there is always room for the whole harvest.',
                    style: TextStyle(
                      color: Color(0xFF62735E),
                      fontSize: 10,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightField extends StatelessWidget {
  const _WeightField({
    required this.controller,
    required this.label,
    required this.help,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String help;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(
              label.startsWith('Expected')
                  ? Icons.scale_outlined
                  : Icons.inventory_2_outlined,
              size: 16,
              color: const Color(0xFF658653),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppTheme.ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Text(
              'kg',
              style: TextStyle(
                color: Color(0xFF7D8A7E),
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        TextFormField(
          key: Key(
            label.startsWith('Expected') ? 'harvest-weight' : 'crate-capacity',
          ),
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            hintText: 'e.g. 127',
            suffixText: 'kg',
          ),
          validator: validator,
        ),
        const SizedBox(height: 5),
        Text(
          help,
          style: const TextStyle(color: Color(0xFF8A958B), fontSize: 9),
        ),
      ],
    );
  }
}

class _CalculateButton extends StatelessWidget {
  const _CalculateButton({
    required this.isSaving,
    required this.isEditing,
    required this.onPressed,
  });

  final bool isSaving;
  final bool isEditing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      key: const Key('calculate-button'),
      onPressed: isSaving ? null : onPressed,
      icon: isSaving
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.calculate_outlined, size: 17),
      label: Text(
        isSaving
            ? (isEditing ? 'Updating…' : 'Calculating…')
            : (isEditing ? 'Update calculation' : 'Calculate crates'),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 47),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
        textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.calculation, required this.onPrint});

  final HarvestCalculation? calculation;
  final VoidCallback? onPrint;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 318),
      padding: const EdgeInsets.fromLTRB(27, 24, 27, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF28583F), Color(0xFF183D2E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'YOUR ESTIMATE',
                style: TextStyle(
                  color: Color(0xFFD3E2CA),
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0x33FFFFFF)),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppTheme.lime,
                  size: 17,
                ),
              ),
            ],
          ),
          if (calculation == null)
            SizedBox(
              height: 220,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      size: 54,
                      color: AppTheme.lime,
                    ),
                    const SizedBox(height: 11),
                    const Text(
                      'Pack with confidence.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontFamily: 'serif',
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your crate count and packing details will show up here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: const Color(0xFFC3D4C3),
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            const SizedBox(height: 23),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    _number(calculation!.requiredCrates),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'serif',
                      fontSize: 67,
                      height: 1,
                      letterSpacing: -3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'crates needed',
                  style: TextStyle(
                    color: Color(0xFFD5E0D1),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              key: const Key('result-produce'),
              calculation!.produce,
              style: const TextStyle(
                color: AppTheme.lime,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              '${_number(calculation!.produceWeightKg)} kg of '
              '${calculation!.produce.toLowerCase()} fits in '
              '${_number(calculation!.requiredCrates)} '
              '${calculation!.requiredCrates == 1 ? 'crate.' : 'crates.'}',
              style: const TextStyle(
                color: Color(0xFFD3DFD2),
                fontSize: 10,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 17),
            const Divider(color: Color(0x33FFFFFF), height: 1),
            const SizedBox(height: 14),
            Wrap(
              spacing: 15,
              runSpacing: 13,
              children: [
                _ResultMetric(
                  label: 'Expected harvest',
                  value: '${_number(calculation!.produceWeightKg)} kg',
                ),
                _ResultMetric(
                  label: 'Each crate holds',
                  value: '${_number(calculation!.crateCapacityKg)} kg',
                ),
                _ResultMetric(
                  label: 'Total crate capacity',
                  value: '${_number(calculation!.totalCapacityKg)} kg',
                ),
              ],
            ),
            const SizedBox(height: 13),
            Text(
              calculation!.spareCapacityKg > 0
                  ? '${_number(calculation!.spareCapacityKg)} kg of spare capacity across your crates.'
                  : 'Every crate is filled to capacity.',
              style: const TextStyle(
                color: Color(0xFFD9E4D7),
                fontSize: 10,
                height: 1.4,
              ),
            ),
            TextButton.icon(
              key: const Key('print-estimate'),
              onPressed: onPrint,
              icon: const Icon(Icons.print_outlined, size: 15),
              label: const Text('Print this estimate'),
              style: TextButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: const Color(0xFFE2EBD8),
                padding: const EdgeInsets.only(left: 0, top: 11),
                textStyle: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultMetric extends StatelessWidget {
  const _ResultMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.sizeOf(context).width > 760 ? 112 : 118),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFFBED0BF), fontSize: 9),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryPage extends StatelessWidget {
  const _HistoryPage({
    required this.history,
    required this.isLoading,
    required this.error,
    required this.confirmIndividualDelete,
    required this.onRetry,
    required this.onEdit,
    required this.onDelete,
    required this.onClear,
  });

  final List<HarvestCalculation> history;
  final bool isLoading;
  final String? error;
  final bool confirmIndividualDelete;
  final VoidCallback onRetry;
  final ValueChanged<HarvestCalculation> onEdit;
  final ValueChanged<String> onDelete;
  final VoidCallback onClear;

  Future<void> _delete(BuildContext context, HarvestCalculation item) async {
    if (confirmIndividualDelete) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => _ConfirmDialog(
          title: 'Delete this calculation?',
          message: 'This saved ${item.produce} estimate will be removed.',
          confirmLabel: 'Delete',
          isDestructive: true,
        ),
      );
      if (confirmed != true) return;
    }
    onDelete(item.id);
  }

  Future<void> _clear(BuildContext context) async {
    if (history.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const _ConfirmDialog(
        title: 'Clear all history?',
        message:
            'Permanently delete all saved calculations? This cannot be undone.',
        confirmLabel: 'Clear all',
        isDestructive: true,
      ),
    );
    if (confirmed == true) onClear();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 480;
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PageIntro(
            eyebrow: 'Your saved plans',
            title: 'Calculation History',
            description: 'Review your recent harvest estimates and keep your packing plans close at hand.',
          ),
          _SurfacePanel(
            padding: EdgeInsets.fromLTRB(
              compact ? 17 : 27,
              22,
              compact ? 17 : 27,
              10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    const heading = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recent estimates',
                          style: TextStyle(
                            color: AppTheme.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          "Your farm's calculation records, saved on this device.",
                          style: TextStyle(
                            color: AppTheme.muted,
                            fontSize: 10,
                            height: 1.4,
                          ),
                        ),
                      ],
                    );
                    final actions = Row(
                      children: [
                        OutlinedButton(
                          key: const Key('clear-history'),
                          onPressed: history.isEmpty
                              ? null
                              : () => _clear(context),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.danger,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: const Size(0, 35),
                          ),
                          child: const Text('Clear all'),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          constraints: const BoxConstraints(minWidth: 27),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEEF3E7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _number(history.length),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF567348),
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    );
                    if (compact && constraints.maxWidth < 370) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          heading,
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerRight,
                            child: actions,
                          ),
                        ],
                      );
                    }
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(child: heading),
                        const SizedBox(width: 8),
                        actions,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 15),
                if (isLoading)
                  const _MessagePanel(message: 'Loading your saved estimates…')
                else if (error != null)
                  _MessagePanel(
                    message: 'Could not load your saved estimates.',
                    details: error,
                    actionLabel: 'Try again',
                    onAction: onRetry,
                  )
                else if (history.isEmpty)
                  const _MessagePanel(
                    message: 'No calculations yet.',
                    details: 'Your next crate plan will be saved here after you calculate an estimate.',
                  )
                else
                  for (final calculation in history)
                    _HistoryRecord(
                      calculation: calculation,
                      onEdit: () => onEdit(calculation),
                      onDelete: () => _delete(context, calculation),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRecord extends StatelessWidget {
  const _HistoryRecord({
    required this.calculation,
    required this.onEdit,
    required this.onDelete,
  });

  final HarvestCalculation calculation;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 480;
    final details =
        '${_formatDate(calculation.calculatedAt)} · '
        '${_number(calculation.crateCapacityKg)} kg per crate';
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFEDF0E9))),
      ),
      child: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const _HistoryMark(),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _HistoryRecordTitle(calculation: calculation),
                    ),
                    Text(
                      '${_number(calculation.requiredCrates)} '
                      '${calculation.requiredCrates == 1 ? 'crate' : 'crates'}',
                      style: _historyResultStyle,
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 41, top: 5),
                  child: Text(details, style: _historyDetailsStyle),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      key: Key('edit-${calculation.id}'),
                      onPressed: onEdit,
                      child: const Text('Edit'),
                    ),
                    IconButton(
                      key: Key('delete-${calculation.id}'),
                      tooltip: 'Delete estimate',
                      onPressed: onDelete,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.delete_outline, size: 19),
                    ),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                const _HistoryMark(),
                const SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: _HistoryRecordTitle(calculation: calculation),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: Text(details, style: _historyDetailsStyle),
                ),
                Text(
                  '${_number(calculation.requiredCrates)} '
                  '${calculation.requiredCrates == 1 ? 'crate' : 'crates'}',
                  style: _historyResultStyle,
                ),
                const SizedBox(width: 7),
                TextButton(
                  key: Key('edit-${calculation.id}'),
                  onPressed: onEdit,
                  child: const Text('Edit'),
                ),
                IconButton(
                  key: Key('delete-${calculation.id}'),
                  tooltip: 'Delete estimate',
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline, size: 19),
                ),
              ],
            ),
    );
  }
}

class _HistoryMark extends StatelessWidget {
  const _HistoryMark();
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4E9),
        borderRadius: BorderRadius.circular(11),
      ),
      child: const Icon(
        Icons.inventory_2_outlined,
        size: 17,
        color: Color(0xFF617C51),
      ),
    );
  }
}

class _HistoryRecordTitle extends StatelessWidget {
  const _HistoryRecordTitle({required this.calculation});

  final HarvestCalculation calculation;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${calculation.produce} · ${_number(calculation.produceWeightKg)} kg',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Color(0xFF344A3B),
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _formatDate(calculation.calculatedAt),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _historyDetailsStyle,
        ),
      ],
    );
  }
}

const _historyDetailsStyle = TextStyle(color: Color(0xFF89948A), fontSize: 9);

const _historyResultStyle = TextStyle(
  color: Color(0xFF375941),
  fontSize: 10,
  fontWeight: FontWeight.w800,
);

class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    this.isDestructive = false,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: isDestructive ? AppTheme.danger : AppTheme.green,
          ),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}

class _ReportsPage extends StatefulWidget {
  const _ReportsPage({
    required this.history,
    required this.isLoading,
    required this.error,
    required this.onRetry,
    required this.onExportError,
  });

  final List<HarvestCalculation> history;
  final bool isLoading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<String> onExportError;

  @override
  State<_ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<_ReportsPage> {
  static const _commonCrops = [
    'Tomato',
    'Potato',
    'Onion',
    'Carrot',
    'Cabbage',
  ];
  final _searchController = TextEditingController();
  String _cropFilter = '';
  DateTime? _dateFrom;
  DateTime? _dateTo;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<HarvestCalculation> get _filteredHistory {
    final search = _searchController.text.trim().toLowerCase();
    return widget.history.where((item) {
      final produce = item.produce.toLowerCase();
      final localDate = item.calculatedAt.toLocal();
      final date = DateTime(localDate.year, localDate.month, localDate.day);
      final matchesCrop =
          _cropFilter.isEmpty ||
          (_cropFilter == 'Other'
              ? !_commonCrops.any((crop) => crop.toLowerCase() == produce)
              : produce == _cropFilter.toLowerCase());
      return matchesCrop &&
          produce.contains(search) &&
          (_dateFrom == null || !date.isBefore(_day(_dateFrom!))) &&
          (_dateTo == null || !date.isAfter(_day(_dateTo!)));
    }).toList();
  }

  DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

  Future<void> _pickDate({required bool from}) async {
    final current = from ? _dateFrom : _dateTo;
    final selected = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      helpText: from ? 'Select start date' : 'Select end date',
    );
    if (selected == null) return;
    setState(() {
      if (from) {
        _dateFrom = selected;
        if (_dateTo != null && _day(_dateTo!).isBefore(_day(selected))) {
          _dateTo = null;
        }
      } else {
        _dateTo = selected;
      }
    });
  }

  Future<void> _exportCsv(List<HarvestCalculation> records) async {
    final rows = <List<String>>[
      [
        'Date',
        'Crop name',
        'Harvest weight (kg)',
        'Crate capacity (kg)',
        'Required crates',
      ],
      for (final item in records)
        [
          item.calculatedAt.toIso8601String(),
          item.produce,
          _number(item.produceWeightKg),
          _number(item.crateCapacityKg),
          _number(item.requiredCrates),
        ],
    ];
    String escape(String value) {
      final safe = RegExp(r'^[=+\-@]').hasMatch(value) ? "'$value" : value;
      return '"${safe.replaceAll('"', '""')}"';
    }

    final csv =
        '\uFEFF${rows.map((row) => row.map(escape).join(',')).join('\r\n')}';
    final fileName =
        'harvest-crate-report-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.csv';
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode(csv),
              mimeType: 'text/csv',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
          subject: 'Harvest Crate Estimator report',
          title: 'Download CSV',
        ),
      );
    } catch (error) {
      widget.onExportError('Could not export the report: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = _filteredHistory;
    final compact = MediaQuery.sizeOf(context).width <= 700;
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PageIntro(
            eyebrow: "Your farm's records",
            title: 'Calculation Reports',
            description:
                'Search, filter and export saved harvest calculations.',
          ),
          _SurfacePanel(
            padding: EdgeInsets.fromLTRB(
              compact ? 16 : 25,
              22,
              compact ? 16 : 25,
              18,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ReportTools(
                  searchController: _searchController,
                  cropFilter: _cropFilter,
                  dateFrom: _dateFrom,
                  dateTo: _dateTo,
                  onSearch: (_) => setState(() {}),
                  onCropChanged: (value) =>
                      setState(() => _cropFilter = value ?? ''),
                  onPickFrom: () => _pickDate(from: true),
                  onPickTo: () => _pickDate(from: false),
                  onClearFrom: () => setState(() => _dateFrom = null),
                  onClearTo: () => setState(() => _dateTo = null),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final header = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Saved calculations',
                          style: TextStyle(
                            color: AppTheme.ink,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${_number(records.length)} '
                          '${records.length == 1 ? 'matching calculation' : 'matching calculations'}',
                          key: const Key('report-count'),
                          style: const TextStyle(
                            color: AppTheme.muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    );
                    final export = FilledButton.icon(
                      key: const Key('export-report'),
                      onPressed: records.isEmpty
                          ? null
                          : () => _exportCsv(records),
                      icon: const Icon(Icons.download_outlined, size: 16),
                      label: const Text('Download CSV'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.green,
                        minimumSize: const Size(0, 38),
                        textStyle: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    );
                    if (constraints.maxWidth <= 480) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          header,
                          const SizedBox(height: 10),
                          Align(alignment: Alignment.centerLeft, child: export),
                        ],
                      );
                    }
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: header),
                        export,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                if (widget.isLoading)
                  const _MessagePanel(message: 'Loading saved calculations…')
                else if (widget.error != null)
                  _MessagePanel(
                    message: 'Could not load saved calculations.',
                    details: widget.error,
                    actionLabel: 'Try again',
                    onAction: widget.onRetry,
                  )
                else if (records.isEmpty)
                  const _MessagePanel(
                    message: 'No saved calculations match these filters.',
                  )
                else
                  compact
                      ? Column(
                          children: [
                            for (final record in records)
                              _ReportMobileRow(calculation: record),
                          ],
                        )
                      : _ReportTable(records: records),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportTools extends StatelessWidget {
  const _ReportTools({
    required this.searchController,
    required this.cropFilter,
    required this.dateFrom,
    required this.dateTo,
    required this.onSearch,
    required this.onCropChanged,
    required this.onPickFrom,
    required this.onPickTo,
    required this.onClearFrom,
    required this.onClearTo,
  });

  final TextEditingController searchController;
  final String cropFilter;
  final DateTime? dateFrom;
  final DateTime? dateTo;
  final ValueChanged<String> onSearch;
  final ValueChanged<String?> onCropChanged;
  final VoidCallback onPickFrom;
  final VoidCallback onPickTo;
  final VoidCallback onClearFrom;
  final VoidCallback onClearTo;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width <= 480;
    final fields = [
      TextField(
        key: const Key('report-search'),
        controller: searchController,
        onChanged: onSearch,
        decoration: const InputDecoration(
          labelText: 'Search crop',
          hintText: 'e.g. Tomato',
          prefixIcon: Icon(Icons.search, size: 18),
        ),
      ),
      DropdownButtonFormField<String>(
        key: const Key('report-crop-filter'),
        initialValue: cropFilter,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Crop type'),
        items: const [
          DropdownMenuItem(value: '', child: Text('All crops')),
          DropdownMenuItem(value: 'Tomato', child: Text('Tomato')),
          DropdownMenuItem(value: 'Potato', child: Text('Potato')),
          DropdownMenuItem(value: 'Onion', child: Text('Onion')),
          DropdownMenuItem(value: 'Carrot', child: Text('Carrot')),
          DropdownMenuItem(value: 'Cabbage', child: Text('Cabbage')),
          DropdownMenuItem(value: 'Other', child: Text('Other')),
        ],
        onChanged: onCropChanged,
      ),
      _DateFilterButton(
        label: 'From date',
        date: dateFrom,
        onTap: onPickFrom,
        onClear: onClearFrom,
      ),
      _DateFilterButton(
        label: 'To date',
        date: dateTo,
        onTap: onPickTo,
        onClear: onClearTo,
      ),
    ];
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) const SizedBox(height: 11),
            fields[i],
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth <= 760;
        final itemWidth = twoColumns ? (constraints.maxWidth - 11) / 2 : null;
        return Wrap(
          spacing: 11,
          runSpacing: 11,
          children: [
            for (final field in fields)
              SizedBox(
                width: itemWidth ?? (constraints.maxWidth - 33) / 4,
                child: field,
              ),
          ],
        );
      },
    );
  }
}

class _DateFilterButton extends StatelessWidget {
  const _DateFilterButton({
    required this.label,
    required this.date,
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final DateTime? date;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: date == null
              ? const Icon(Icons.calendar_month_outlined, size: 18)
              : IconButton(
                  tooltip: 'Clear $label',
                  onPressed: onClear,
                  icon: const Icon(Icons.close, size: 16),
                ),
        ),
        child: Text(
          date == null ? 'Select date' : DateFormat.yMMMd().format(date!),
          style: TextStyle(
            color: date == null ? const Color(0xFFAEB8AC) : AppTheme.ink,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _ReportTable extends StatelessWidget {
  const _ReportTable({required this.records});

  final List<HarvestCalculation> records;

  @override
  Widget build(BuildContext context) {
    const headerStyle = TextStyle(
      color: Color(0xFF68796A),
      fontSize: 9,
      fontWeight: FontWeight.w800,
    );
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFE8EDE5)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _ReportTableRow(
            cells: const [
              Text('Date', style: headerStyle),
              Text('Crop', style: headerStyle),
              Text('Harvest (kg)', style: headerStyle),
              Text('Crate capacity (kg)', style: headerStyle),
              Text('Crates', style: headerStyle),
            ],
            isHeader: true,
          ),
          for (final item in records)
            _ReportTableRow(
              cells: [
                Text(_formatDate(item.calculatedAt)),
                Text(item.produce),
                Text(_number(item.produceWeightKg)),
                Text(_number(item.crateCapacityKg)),
                Text(_number(item.requiredCrates)),
              ],
            ),
        ],
      ),
    );
  }
}

class _ReportTableRow extends StatelessWidget {
  const _ReportTableRow({required this.cells, this.isHeader = false});

  final List<Widget> cells;
  final bool isHeader;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(
        color: isHeader ? const Color(0xFFF7F9F5) : Colors.white,
        border: const Border(bottom: BorderSide(color: Color(0xFFEDF0E9))),
      ),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(
              flex: i == 0 || i == 3 ? 2 : 1,
              child: DefaultTextStyle(
                style: TextStyle(
                  color: isHeader ? const Color(0xFF68796A) : AppTheme.ink,
                  fontSize: isHeader ? 9 : 10,
                  fontWeight: isHeader ? FontWeight.w800 : FontWeight.w500,
                ),
                child: cells[i],
              ),
            ),
        ],
      ),
    );
  }
}

class _ReportMobileRow extends StatelessWidget {
  const _ReportMobileRow({required this.calculation});

  final HarvestCalculation calculation;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFEDF0E9))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  calculation.produce,
                  style: const TextStyle(
                    color: AppTheme.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${_number(calculation.requiredCrates)} '
                '${calculation.requiredCrates == 1 ? 'crate' : 'crates'}',
                style: _historyResultStyle,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${_formatDate(calculation.calculatedAt)} · '
            '${_number(calculation.produceWeightKg)} kg harvest · '
            '${_number(calculation.crateCapacityKg)} kg capacity',
            style: _historyDetailsStyle,
          ),
        ],
      ),
    );
  }
}

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({
    required this.confirmIndividualDelete,
    required this.onPreferenceChanged,
  });

  final bool confirmIndividualDelete;
  final ValueChanged<bool> onPreferenceChanged;

  @override
  Widget build(BuildContext context) {
    return _PageScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PageIntro(
            eyebrow: 'Make it work for your farm',
            title: 'Settings',
            description: 'Application details, calculation guidance and your preferences.',
          ),
          _SurfacePanel(
            padding: const EdgeInsets.fromLTRB(24, 23, 24, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'About the estimator',
                  style: TextStyle(
                    color: AppTheme.ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  "Harvest Crate Estimator helps farmers plan packing supplies from expected harvest weights. Your records are stored locally on this device.",
                  style: _bodyStyle,
                ),
                const SizedBox(height: 7),
                _SettingsRow(
                  title: 'Calculation method',
                  description: 'Required crates = ceiling of harvest weight divided by individual crate capacity. Any partial crate is rounded up.',
                ),
                _SettingsRow(
                  title: 'Units',
                  description: 'All weights and capacities are entered and reported in kilograms (kg).',
                ),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: Color(0xFFEDF0E9))),
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Confirm individual deletions',
                              style: TextStyle(
                                color: AppTheme.ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Ask before removing one calculation from the history.',
                              style: _bodyStyle,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Switch(
                        key: const Key('confirm-delete-setting'),
                        value: confirmIndividualDelete,
                        onChanged: onPreferenceChanged,
                        activeThumbColor: AppTheme.green,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFEDF0E9))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(description, style: _bodyStyle),
        ],
      ),
    );
  }
}

String _number(num value) {
  return NumberFormat('#,##0.###').format(value);
}

String _formatDate(DateTime value) {
  return DateFormat.yMMMd().add_jm().format(value.toLocal());
}
