import 'package:flutter_test/flutter_test.dart';
import 'package:recycling_symbol_decoder/core/models/recycling_catalog.dart';
import 'package:recycling_symbol_decoder/core/models/recycling_symbol.dart';
import 'package:recycling_symbol_decoder/core/utils/recycling_search.dart';

void main() {
  test('search matches codes, material names, and common item examples', () {
    expect(
      filterSymbols(recyclingSymbols, query: '2').map((item) => item.id),
      contains('plastic-2'),
    );
    expect(
      filterSymbols(recyclingSymbols, query: 'milk jug').map((item) => item.id),
      contains('plastic-2'),
    );
    expect(
      filterSymbols(
        recyclingSymbols,
        query: 'aluminium',
      ).map((item) => item.id),
      contains('metal-41'),
    );
  });

  test('category and visual style filters combine', () {
    final results = filterSymbols(
      recyclingSymbols,
      category: RecyclingCategory.plastics,
      arrowStyle: ArrowStyle.thin,
    );

    expect(results, isNotEmpty);
    expect(
      results.every(
        (symbol) =>
            symbol.category == RecyclingCategory.plastics &&
            symbol.arrowStyle == ArrowStyle.thin,
      ),
      isTrue,
    );
    expect(
      results.map((symbol) => symbol.code),
      containsAll(['3', '4', '6', '7']),
    );
  });
}
