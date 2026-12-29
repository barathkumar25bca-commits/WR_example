import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:harvest_crate_estimator/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('home shows FIELD PLANNING TOOL branding and all destinations', (
    tester,
  ) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    await tester.pumpAndSettle();

    expect(find.text('FIELD PLANNING TOOL'), findsOneWidget);
    expect(find.byKey(const Key('home-hero-title')), findsOneWidget);
    expect(find.text('Dashboard overview'), findsOneWidget);
    expect(find.text('Total calculations'), findsOneWidget);
    expect(find.text('Total harvest weight'), findsOneWidget);
    expect(find.text('Total crates estimated'), findsOneWidget);
    for (final destination in [
      'navigation-home',
      'navigation-crate-calculator',
      'navigation-history',
      'navigation-reports',
      'navigation-settings',
    ]) {
      expect(find.byKey(Key(destination)), findsOneWidget);
    }
  });

  testWidgets('calculates, edits, and deletes a produce-specific estimate', (
    tester,
  ) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    await tester.pumpAndSettle();
    await _openCalculator(tester);
    await _chooseProduce(tester, 'Tomato');
    await tester.enterText(find.byKey(const Key('harvest-weight')), '127');
    await tester.enterText(find.byKey(const Key('crate-capacity')), '25');
    await tester.ensureVisible(find.byKey(const Key('calculate-button')));
    await tester.tap(find.byKey(const Key('calculate-button')));
    await tester.pumpAndSettle();

    expect(find.text('6'), findsOneWidget);
    expect(find.byKey(const Key('result-produce')), findsOneWidget);
    expect(find.byKey(const Key('print-estimate')), findsOneWidget);

    await _openCalculator(tester);
    await _chooseProduce(tester, 'Potato', currentValue: 'Tomato');
    await tester.enterText(find.byKey(const Key('harvest-weight')), '100');
    await tester.enterText(find.byKey(const Key('crate-capacity')), '25');
    await tester.ensureVisible(find.byKey(const Key('calculate-button')));
    await tester.tap(find.byKey(const Key('calculate-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('navigation-history')));
    await tester.pumpAndSettle();
    expect(find.text('Tomato · 127 kg'), findsOneWidget);
    expect(find.text('Potato · 100 kg'), findsOneWidget);

    await tester.tap(find.text('Edit').last);
    await tester.pumpAndSettle();
    expect(find.text('Update calculation'), findsOneWidget);
    expect(find.byKey(const ValueKey('produce-type-Tomato')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('harvest-weight')), '150');
    await tester.ensureVisible(find.byKey(const Key('calculate-button')));
    await tester.tap(find.byKey(const Key('calculate-button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('navigation-history')));
    await tester.pumpAndSettle();
    expect(find.text('Tomato · 150 kg'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete estimate').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Potato · 100 kg'), findsOneWidget);

    await tester.tap(find.byKey(const Key('clear-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all').last);
    await tester.pumpAndSettle();
    expect(find.text('No calculations yet.'), findsOneWidget);
  });

  testWidgets(
    'reports filter saved calculations and settings persist choices',
    (tester) async {
      await tester.pumpWidget(const HarvestCrateEstimatorApp());
      await tester.pumpAndSettle();
      await _openCalculator(tester);
      await _chooseProduce(tester, 'Tomato');
      await tester.enterText(find.byKey(const Key('harvest-weight')), '127');
      await tester.enterText(find.byKey(const Key('crate-capacity')), '25');
      await tester.ensureVisible(find.byKey(const Key('calculate-button')));
      await tester.tap(find.byKey(const Key('calculate-button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('navigation-reports')));
      await tester.pumpAndSettle();
      expect(find.text('Calculation Reports'), findsOneWidget);
      expect(find.text('1 matching calculation'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('report-search')), 'potato');
      await tester.pumpAndSettle();
      expect(find.text('0 matching calculations'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('report-search')), 'tomato');
      await tester.pumpAndSettle();
      expect(find.text('1 matching calculation'), findsOneWidget);

      await tester.tap(find.byKey(const Key('navigation-settings')));
      await tester.pumpAndSettle();
      expect(find.text('Calculation method'), findsOneWidget);
      expect(find.text('Units'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('confirm-delete-setting')),
      );
      await tester.tap(find.byKey(const Key('confirm-delete-setting')));
      await tester.pumpAndSettle();
      final preferences = await SharedPreferences.getInstance();
      expect(preferences.getBool('harvest_confirm_delete'), isFalse);
    },
  );

  testWidgets('all sections remain scrollable and usable at 320 pixels wide', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    await tester.pumpAndSettle();
    expect(find.text('FIELD PLANNING TOOL'), findsOneWidget);
    expect(find.byKey(const Key('navigation-reports')), findsOneWidget);

    await _openCalculator(tester);
    await _chooseProduce(tester, 'Potato');
    await tester.enterText(find.byKey(const Key('harvest-weight')), '127');
    await tester.enterText(find.byKey(const Key('crate-capacity')), '25');
    await tester.ensureVisible(find.byKey(const Key('calculate-button')));
    await tester.tap(find.byKey(const Key('calculate-button')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('crates needed'));
    expect(find.text('6'), findsOneWidget);

    await tester.tap(find.byKey(const Key('navigation-history')));
    await tester.pumpAndSettle();
    expect(find.text('Potato · 127 kg'), findsOneWidget);

    await tester.tap(find.byKey(const Key('navigation-reports')));
    await tester.pumpAndSettle();
    expect(find.text('Calculation Reports'), findsOneWidget);
    await tester.tap(find.byKey(const Key('navigation-settings')));
    await tester.pumpAndSettle();
    expect(find.text('Confirm individual deletions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('other produce requires a name before calculation', (
    tester,
  ) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    await tester.pumpAndSettle();
    await _openCalculator(tester);
    await _chooseProduce(tester, 'Other');

    expect(find.byKey(const Key('other-produce')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('harvest-weight')), '127');
    await tester.enterText(find.byKey(const Key('crate-capacity')), '25');
    await tester.ensureVisible(find.byKey(const Key('calculate-button')));
    await tester.tap(find.byKey(const Key('calculate-button')));
    await tester.pumpAndSettle();
    expect(find.text('Enter the name of the other produce.'), findsOneWidget);
  });
}

Future<void> _openCalculator(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('navigation-crate-calculator')));
  await tester.pumpAndSettle();
}

Future<void> _chooseProduce(
  WidgetTester tester,
  String produce, {
  String currentValue = '',
}) async {
  final selector = find.byKey(ValueKey('produce-type-$currentValue'));
  await tester.ensureVisible(selector);
  await tester.tap(selector);
  await tester.pumpAndSettle();
  await tester.tap(find.text(produce).last);
  await tester.pumpAndSettle();
}
