import 'dart:convert';

import 'package:lab4/lab4.dart';
import 'package:test/test.dart';

Recipe sampleRecipe() => Recipe(
  title: 'Borscht',
  cuisine: 'Ukrainian',
  minutes: 60,
  difficulty: Difficulty.medium,
  ingredients: [Ingredient('Beetroot', 300, Unit.gram)],
  addedAt: DateTime.utc(2026, 12, 19),
);

void main() {
  group('Recipe model', () {
    test('generates recipe ID', () {
      expect(sampleRecipe().id, 'ukrainian:borscht');
    });

    test('serializes and deserializes JSON', () {
      final original = sampleRecipe();
      final restored = Recipe.fromJson(
        jsonDecode(jsonEncode(original.toJson())) as Map<String, Object?>,
      );

      expect(restored.toJson(), original.toJson());
    });

    test('rejects invalid ingredient quantity', () {
      expect(() => Ingredient('Salt', -1, Unit.gram), throwsArgumentError);
    });

    test('rejects invalid recipe JSON', () {
      expect(() => Recipe.fromJson({'title': 123}), throwsFormatException);
    });

    test('ingredients list is immutable', () {
      final recipe = sampleRecipe();

      expect(() => recipe.ingredients.clear(), throwsUnsupportedError);
    });
  });
}
