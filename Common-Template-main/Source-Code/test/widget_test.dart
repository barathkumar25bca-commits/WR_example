import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:recycling_symbol_decoder/app.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('lookup filters common items and opens a symbol detail', (
    tester,
  ) async {
    await tester.pumpWidget(const RecyclingSymbolDecoderApp());
    await tester.pumpAndSettle();

    expect(find.text('Recycling Symbol Decoder'), findsOneWidget);
    expect(find.byKey(const Key('tab-lookup')), findsOneWidget);
    expect(find.byKey(const Key('tab-saved')), findsOneWidget);
    expect(find.byKey(const Key('tab-guide')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('symbol-search')), 'milk jug');
    await tester.pumpAndSettle();
    expect(find.textContaining('High-density polyethylene'), findsOneWidget);
    final symbolCard = find.byKey(const Key('symbol-card-plastic-2'));
    await tester.ensureVisible(symbolCard);
    await tester.tap(symbolCard);
    await tester.pumpAndSettle();
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getStringList('recycling_recent'),
      contains('plastic-2'),
    );
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
      isTrue,
    );
    await tester.drag(
      find.byKey(const Key('symbol-detail-content')),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(find.text('How to Dispose'), findsOneWidget);
    expect(find.text('Milk jugs'), findsOneWidget);
  });

  testWidgets('quick number pad opens the matching plastic detail', (
    tester,
  ) async {
    await tester.pumpWidget(const RecyclingSymbolDecoderApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick-number-pad')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4').last);
    await tester.pumpAndSettle();

    expect(find.text('Low-density polyethylene'), findsOneWidget);
    expect(find.text('Bread bags'), findsOneWidget);
    await tester.drag(
      find.byKey(const Key('symbol-detail-content')),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(find.text('How to Dispose'), findsOneWidget);
  });

  testWidgets('bookmarks persist in Saved and support personal notes', (
    tester,
  ) async {
    await tester.pumpWidget(const RecyclingSymbolDecoderApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save symbol').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Saved').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('Polyethylene terephthalate'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit note').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Water bottle');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Water bottle'), findsOneWidget);

    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getStringList('recycling_bookmarks'),
      contains('plastic-1'),
    );
    expect(preferences.getString('recycling_notes'), contains('Water bottle'));
  });

  testWidgets('guide quiz responds to an answer immediately', (tester) async {
    await tester.pumpWidget(const RecyclingSymbolDecoderApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tab-guide')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      2,
    );
    await tester.drag(
      find.byKey(const Key('guide-content')),
      const Offset(0, -450),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rinse it clean'));
    await tester.pumpAndSettle();
    expect(find.text('That’s right!'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
  });
}
