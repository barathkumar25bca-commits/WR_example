import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:harvest_crate_estimator/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('app opens on the estimator tab', (tester) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());

    expect(find.text('Harvest Crate Estimator'), findsOneWidget);
    expect(find.text('Plan your harvest'), findsOneWidget);
    expect(find.byKey(const Key('produce-weight')), findsOneWidget);
    expect(find.text('Expected harvest weight'), findsOneWidget);
    expect(find.byKey(const Key('crate-capacity')), findsOneWidget);
    expect(find.text('Crate capacity'), findsOneWidget);
    expect(find.text('Estimator'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('all sections remain usable on a narrow mobile screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Calculate'));
    await tester.enterText(find.byKey(const Key('produce-weight')), '127');
    await tester.enterText(find.byKey(const Key('crate-capacity')), '25');
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('crates required'));
    expect(find.text('6'), findsOneWidget);

    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('6 crates'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete estimate'));
    await tester.pumpAndSettle();
    expect(find.text('No estimates yet'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('System'), findsOneWidget);
    expect(find.text('Light'), findsOneWidget);
    expect(find.text('Dark'), findsOneWidget);
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom navigation switches sections', (tester) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('Your estimates'), findsOneWidget);
  });

  testWidgets('calculates and rounds a partial crate up', (tester) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), '127');
    await tester.enterText(fields.at(1), '25');
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();

    expect(find.text('6'), findsOneWidget);
    expect(find.text('crates required'), findsOneWidget);
  });

  testWidgets('requires positive values before calculating', (tester) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();

    expect(find.text('Enter the expected harvest weight.'), findsOneWidget);
    expect(find.text('Enter a crate capacity.'), findsOneWidget);
    expect(find.text('crates required'), findsNothing);
  });

  testWidgets('shows a message when the crate count overflows', (tester) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), '1e308');
    await tester.enterText(fields.at(1), '1e-308');
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'The crate count is too large for these values. '
        'Check the units and try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('saves a calculation in history', (tester) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    final fields = find.byType(TextFormField);

    await tester.enterText(fields.at(0), '127');
    await tester.enterText(fields.at(1), '25');
    await tester.tap(find.text('Calculate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();

    expect(find.text('6 crates'), findsOneWidget);
    expect(find.textContaining('127 kg produce'), findsOneWidget);
  });

  testWidgets('persists a selected appearance mode', (tester) async {
    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    final preferences = await SharedPreferences.getInstance();

    expect(app.themeMode, ThemeMode.dark);
    expect(preferences.getString('harvest_theme_mode'), 'dark');
  });

  testWidgets('restores the saved appearance mode', (tester) async {
    SharedPreferences.setMockInitialValues({'harvest_theme_mode': 'dark'});

    await tester.pumpWidget(const HarvestCrateEstimatorApp());
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });
}
