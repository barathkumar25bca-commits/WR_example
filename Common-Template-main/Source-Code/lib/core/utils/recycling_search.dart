import '../models/recycling_symbol.dart';

List<RecyclingSymbol> filterSymbols(
  Iterable<RecyclingSymbol> symbols, {
  String query = '',
  RecyclingCategory? category,
  ArrowStyle? arrowStyle,
}) {
  final normalizedQuery = query.trim().toLowerCase();
  return symbols.where((symbol) {
    if (category != null && symbol.category != category) return false;
    if (arrowStyle != null && symbol.arrowStyle != arrowStyle) return false;
    if (normalizedQuery.isEmpty) return true;

    return <String>[
      symbol.id,
      symbol.code,
      symbol.abbreviation,
      symbol.name,
      symbol.description,
      ...symbol.examples,
    ].any((value) => value.toLowerCase().contains(normalizedQuery));
  }).toList();
}

String categoryLabel(RecyclingCategory category) => switch (category) {
  RecyclingCategory.plastics => 'Plastics',
  RecyclingCategory.paper => 'Paper',
  RecyclingCategory.metal => 'Metal',
  RecyclingCategory.glass => 'Glass',
  RecyclingCategory.special => 'Special',
};

String statusLabel(RecyclingStatus status) => switch (status) {
  RecyclingStatus.recyclable => 'Recyclable',
  RecyclingStatus.checkLocally => 'Check Locally',
  RecyclingStatus.trash => 'Trash',
};
