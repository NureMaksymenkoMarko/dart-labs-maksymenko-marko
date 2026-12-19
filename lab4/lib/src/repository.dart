import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'recipe.dart';

/// Файлове сховище рецептів у форматі JSON.
final class RecipeRepository {
  /// Створює сховище у вказаному каталозі.
  RecipeRepository(String directory) : _directory = Directory(directory);

  final Directory _directory;

  Future<void> _tail = Future<void>.value();

  File get _file => File(p.join(_directory.path, 'recipes.json'));

  /// Завантажує всі збережені рецепти.
  Future<List<Recipe>> loadAll() async {
    if (!await _file.exists()) {
      return [];
    }

    final Object? decoded = jsonDecode(await _file.readAsString());

    if (decoded is! List<Object?>) {
      throw const FormatException('Очікується масив рецептів');
    }

    return decoded.map(decodeRecipe).toList();
  }

  /// Повертає рецепт за ідентифікатором.
  Future<Recipe?> findById(String id) async {
    for (final recipe in await loadAll()) {
      if (recipe.id == id) {
        return recipe;
      }
    }
    return null;
  }

  /// Додає один рецепт.
  Future<void> add(Recipe recipe) => addAll([recipe]);

  /// Послідовно додає рецепти без дублювання.
  Future<void> addAll(List<Recipe> recipes) {
    final operation = _tail.then<void>((_) async {
      final existing = await loadAll();
      final ids = existing.map((recipe) => recipe.id).toSet();

      for (final recipe in recipes) {
        if (!ids.add(recipe.id)) {
          throw StateError('Рецепт уже існує: ${recipe.id}');
        }
      }

      await _directory.create(recursive: true);

      final data = [
        ...existing,
        ...recipes,
      ].map((recipe) => recipe.toJson()).toList();

      final temporary = File(p.join(_directory.path, 'recipes.json.tmp'));

      await temporary.writeAsString(
        const JsonEncoder.withIndent('  ').convert(data),
        flush: true,
      );

      await temporary.rename(_file.path);
    });

    _tail = operation.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );

    return operation;
  }
}

/// Перетворює об’єкт JSON на рецепт із перевіркою типу.
Recipe decodeRecipe(Object? value) {
  if (value is! Map<String, Object?>) {
    throw const FormatException('Очікується JSON-об’єкт');
  }
  return Recipe.fromJson(value);
}

/// Потоково читає рецепти з файлу JSON Lines.
Stream<Recipe> readRecipeLines(String path) async* {
  final lines = File(path)
      .openRead()
      .transform(utf8.decoder)
      .transform(const LineSplitter());

  await for (final line in lines) {
    if (line.trim().isEmpty) {
      continue;
    }

    yield decodeRecipe(jsonDecode(line));
  }
}
