enum RecyclingCategory { plastics, paper, metal, glass, special }

enum RecyclingStatus { recyclable, checkLocally, trash }

enum ArrowStyle { solid, thin, crossedOutBin }

class RecyclingSymbol {
  const RecyclingSymbol({
    required this.id,
    required this.code,
    required this.abbreviation,
    required this.name,
    required this.category,
    required this.description,
    required this.examples,
    required this.status,
    required this.disposalSteps,
    required this.iconNumber,
    required this.arrowStyle,
    required this.decompositionTime,
    required this.impact,
    this.dropOffSearch,
  });

  final String id;
  final String code;
  final String abbreviation;
  final String name;
  final RecyclingCategory category;
  final String description;
  final List<String> examples;
  final RecyclingStatus status;
  final List<String> disposalSteps;
  final int iconNumber;
  final ArrowStyle arrowStyle;
  final String decompositionTime;
  final String impact;
  final String? dropOffSearch;
}
