import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';

import 'recipe.dart';
import 'repository.dart';
import 'remote_recipe.dart';

/// Створює парсер команд та параметрів застосунку.
ArgParser buildParser() {
  final parser = ArgParser()
    ..addFlag('help', abbr: 'h', negatable: false)
    ..addOption('data-dir', defaultsTo: 'data');

  parser.addCommand('seed');

  parser.addCommand('list')
    ..addOption('cuisine')
    ..addOption('max-minutes');

  parser.addCommand('add').addOption('file');

  parser.addCommand('scan').addOption('file');

  parser.addCommand('shopping');
  parser.addCommand('fetch').addOption('id', defaultsTo: '1');

  return parser;
}

/// Виконує консольну команду та повертає код завершення.
Future<int> runCli(
  List<String> arguments, {
  required void Function(String) out,
  required void Function(String) err,
}) async {
  try {
    final parser = buildParser();
    final result = parser.parse(arguments);
    final command = result.command;

    if (result['help'] as bool || command == null) {
      out(parser.usage);
      out('Commands: seed, list, add, scan, shopping, fetch');
      for (final entry in parser.commands.entries) {
        out('${entry.key}: ${entry.value.usage}');
      }
      return 0;
    }

    final repository = RecipeRepository(result['data-dir'] as String);

    switch (command.name) {
      case 'seed':
        await repository.addAll(_demoRecipes());
        out('Sample recipes saved.');
        return 0;

      case 'list':
        final cuisine = command['cuisine'] as String?;
        final rawMinutes = command['max-minutes'] as String?;
        final minutes = rawMinutes == null ? null : int.tryParse(rawMinutes);

        if (rawMinutes != null && (minutes == null || minutes <= 0)) {
          throw const FormatException('Invalid maximum duration');
        }

        final recipes = (await repository.loadAll()).where((recipe) {
          return (cuisine == null ||
                  recipe.cuisine.toLowerCase() == cuisine.toLowerCase()) &&
              (minutes == null || recipe.minutes <= minutes);
        }).toList();

        for (final recipe in recipes) {
          out('${recipe.id} | ${recipe.minutes} min');
        }

        out('Total: ${recipes.length}');
        return 0;

      case 'add':
        final path = command['file'] as String?;

        if (path == null) {
          throw const FormatException('Required option: --file');
        }

        final recipe = decodeRecipe(
          jsonDecode(await File(path).readAsString()),
        );

        await repository.add(recipe);
        out('Added: ${recipe.id}');
        return 0;

      case 'scan':
        final path = command['file'] as String?;

        if (path == null) {
          throw const FormatException('Required option: --file');
        }

        var count = 0;

        await for (final recipe in readRecipeLines(path)) {
          count++;
          out('Read: ${recipe.title}');
        }

        out('Records read: $count');
        return 0;

      case 'fetch':
        final id = int.tryParse(command['id'] as String);

        if (id == null || id <= 0) {
          throw const FormatException('Invalid remote recipe ID');
        }

        final recipe = await fetchRemoteRecipe(id);

        out('Remote recipe: ${recipe.title}');
        out('Cuisine: ${recipe.cuisine}');
        out('Duration: ${recipe.minutes} min');
        out('Difficulty: ${recipe.difficulty}');
        out('Ingredients: ${recipe.ingredients.join(", ")}');
        return 0;

      case 'shopping':
        final totals = <String, double>{};

        for (final recipe in await repository.loadAll()) {
          for (final ingredient in recipe.ingredients) {
            final key = '${ingredient.name} (${ingredient.unit.name})';

            totals.update(
              key,
              (value) => value + ingredient.quantity,
              ifAbsent: () => ingredient.quantity,
            );
          }
        }

        for (final entry in totals.entries) {
          out('${entry.key}: ${entry.value}');
        }
        return 0;

      default:
        throw const FormatException('Unknown command');
    }
  } on RemoteRecipeException catch (error) {
    err(error.toString());
    return 1;
  } on FormatException catch (error) {
    err(error.toString());
    return 1;
  } on FileSystemException catch (error) {
    err(error.toString());
    return 1;
  } on StateError catch (error) {
    err(error.toString());
    return 1;
  } on ArgumentError catch (error) {
    err(error.toString());
    return 1;
  }
}

List<Recipe> _demoRecipes() => [
  Recipe(
    title: 'Borscht',
    cuisine: 'Ukrainian',
    minutes: 60,
    difficulty: Difficulty.medium,
    ingredients: [
      Ingredient('Beetroot', 300, Unit.gram),
      Ingredient('Potatoes', 200, Unit.gram),
    ],
    addedAt: DateTime.now(),
  ),
  Recipe(
    title: 'Pasta',
    cuisine: 'Italian',
    minutes: 25,
    difficulty: Difficulty.easy,
    ingredients: [
      Ingredient('Pasta', 250, Unit.gram),
      Ingredient('Tomatoes', 150, Unit.gram),
    ],
    addedAt: DateTime.now(),
  ),
];
