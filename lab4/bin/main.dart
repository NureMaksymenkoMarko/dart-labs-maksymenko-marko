import 'dart:convert';

import 'package:lab4/lab4.dart';

void main() {
  final recipe = Recipe(
    title: 'Borscht',
    cuisine: 'Ukrainian',
    minutes: 60,
    difficulty: Difficulty.medium,
    ingredients: [
      Ingredient('Beetroot', 300, Unit.gram),
      Ingredient('Potatoes', 200, Unit.gram),
    ],
    addedAt: DateTime.utc(2026, 12, 19),
  );

  final json = jsonEncode(recipe.toJson());

  print('Recipe: ${recipe.title}');
  print('ID: ${recipe.id}');
  print('JSON: $json');

  final restored = Recipe.fromJson(jsonDecode(json) as Map<String, Object?>);

  print('Restored recipe: ${restored.title}');
}
