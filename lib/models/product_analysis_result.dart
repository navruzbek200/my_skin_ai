class ProductIngredient {
  final String name;
  final String function;
  final String rating;

  const ProductIngredient({
    required this.name,
    required this.function,
    required this.rating,
  });

  factory ProductIngredient.fromJson(Map<String, dynamic> json) {
    return ProductIngredient(
      name: json['name'] as String? ?? '',
      function: json['function'] as String? ?? '',
      rating: json['rating'] as String? ?? 'neutral',
    );
  }
}

class SkinTypeSuitability {
  final String type;
  final int score;
  final String reason;

  const SkinTypeSuitability({
    required this.type,
    required this.score,
    required this.reason,
  });
}

class IngredientFlag {
  final String ingredient;
  final String concern;
  final String severity;

  const IngredientFlag({
    required this.ingredient,
    required this.concern,
    required this.severity,
  });

  factory IngredientFlag.fromJson(Map<String, dynamic> json) {
    return IngredientFlag(
      ingredient: json['ingredient'] as String? ?? '',
      concern: json['concern'] as String? ?? '',
      severity: json['severity'] as String? ?? 'low',
    );
  }
}

class ProductAnalysisResult {
  final String? productType;
  final String? productName;
  final List<ProductIngredient> ingredients;
  final List<String> keyIngredients;
  final Map<String, SkinTypeSuitability> skinTypeSuitability;
  final List<IngredientFlag> flags;
  final String recommendationUz;
  final String recommendationEn;

  const ProductAnalysisResult({
    this.productType,
    this.productName,
    required this.ingredients,
    required this.keyIngredients,
    required this.skinTypeSuitability,
    required this.flags,
    required this.recommendationUz,
    required this.recommendationEn,
  });

  factory ProductAnalysisResult.fromJson(Map<String, dynamic> json) {
    final ingredientsList =
        (json['ingredients'] as List<dynamic>?)
            ?.map((e) => ProductIngredient.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final keyIngredients =
        (json['key_ingredients'] as List<dynamic>?)
            ?.map((e) => e as String)
            .toList() ??
        [];

    final suitabilityMap = <String, SkinTypeSuitability>{};
    final suitabilityJson =
        json['skin_type_suitability'] as Map<String, dynamic>?;
    if (suitabilityJson != null) {
      for (final entry in suitabilityJson.entries) {
        final data = entry.value as Map<String, dynamic>;
        suitabilityMap[entry.key] = SkinTypeSuitability(
          type: entry.key,
          score: (data['score'] as num?)?.toInt() ?? 3,
          reason: data['reason'] as String? ?? '',
        );
      }
    }

    final flags =
        (json['flags'] as List<dynamic>?)
            ?.map((e) => IngredientFlag.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final recommendationUz = json['recommendation_uz'] as String? ?? '';
    final recommendationEn = json['recommendation_en'] as String? ?? '';
    if (ingredientsList.isEmpty &&
        keyIngredients.isEmpty &&
        suitabilityMap.isEmpty &&
        flags.isEmpty &&
        recommendationUz.trim().isEmpty &&
        recommendationEn.trim().isEmpty) {
      throw const FormatException('Product analysis is missing');
    }
    return ProductAnalysisResult(
      productType: json['product_type'] as String?,
      productName: json['product_name'] as String?,
      ingredients: ingredientsList,
      keyIngredients: keyIngredients,
      skinTypeSuitability: suitabilityMap,
      flags: flags,
      recommendationUz: recommendationUz,
      recommendationEn: recommendationEn,
    );
  }
}
