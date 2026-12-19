import 'dart:convert';
import 'dart:io';

import 'package:lab4/lab4.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

Recipe _sample([String title = 'Borscht']) => Recipe(
  title: title,
  cuisine: 'Ukrainian',
  minutes: 60,
  difficulty: Difficulty.medium,
  ingredients: [Ingredient('Beetroot', 300, Unit.gram)],
  addedAt: DateTime.utc(2026, 12, 19),
);

Future<void> _withRepository(
  Future<void> Function(RecipeRepository, Directory) action,
) async {
  final directory = await Directory.systemTemp.createTemp('dart_lab4_');

  try {
    await action(RecipeRepository(directory.path), directory);
  } finally {
    await directory.delete(recursive: true);
  }
}

void main() {
  group('JSON repository', () {
    test('missing file returns empty list', () async {
      await _withRepository((repository, directory) async {
        expect(await repository.loadAll(), isEmpty);
      });
    });

    test('persists recipes across repository instances', () async {
      await _withRepository((repository, directory) async {
        await repository.add(_sample());

        final reopened = RecipeRepository(directory.path);
        final recipe = await reopened.findById('ukrainian:borscht');

        expect(recipe?.title, 'Borscht');
      });
    });

    test('rejects duplicate recipe', () async {
      await _withRepository((repository, directory) async {
        await repository.add(_sample());

        await expectLater(repository.add(_sample()), throwsStateError);

        expect(await repository.loadAll(), hasLength(1));
      });
    });

    test('serializes concurrent writes', () async {
      await _withRepository((repository, directory) async {
        await Future.wait([
          repository.add(_sample('First')),
          repository.add(_sample('Second')),
        ]);

        expect(await repository.loadAll(), hasLength(2));
      });
    });

    test('reads JSON Lines through stream', () async {
      await _withRepository((repository, directory) async {
        final file = File(p.join(directory.path, 'recipes.jsonl'));

        await file.writeAsString(
          [
            jsonEncode(_sample('First').toJson()),
            jsonEncode(_sample('Second').toJson()),
          ].join('\n'),
        );

        final recipes = await readRecipeLines(file.path).toList();
        expect(recipes, hasLength(2));
      });
    });
  });

  group('CLI', () {
    test('parses command and options', () {
      final args = buildParser().parse([
        '--data-dir',
        'test-data',
        'list',
        '--max-minutes',
        '30',
      ]);

      expect(args['data-dir'], 'test-data');
      expect(args.command?.name, 'list');
      expect(args.command?['max-minutes'], '30');
    });

    test('returns failure for invalid duration', () async {
      final errors = <String>[];

      final code = await runCli(
        ['list', '--max-minutes', '-5'],
        out: (_) {},
        err: errors.add,
      );

      expect(code, 1);
      expect(errors, isNotEmpty);
    });
  });

  group('Shelf handlers', () {
    test('GET list returns JSON and filters by cuisine', () async {
      await _withRepository((repository, directory) async {
        await repository.add(_sample());

        final response = await buildHandler(repository)(
          Request('GET', Uri.parse('http://localhost/items?cuisine=Ukrainian')),
        );

        expect(response.statusCode, 200);
        expect(response.headers['content-type'], contains('application/json'));
        final body = jsonDecode(await response.readAsString());
        expect(body, hasLength(1));
      });
    });

    test('GET by ID returns recipe', () async {
      await _withRepository((repository, directory) async {
        await repository.add(_sample());

        final response = await buildHandler(repository)(
          Request('GET', Uri.parse('http://localhost/items/ukrainian:borscht')),
        );

        expect(response.statusCode, 200);
      });
    });

    test('unknown recipe returns 404', () async {
      await _withRepository((repository, directory) async {
        final response = await buildHandler(repository)(
          Request('GET', Uri.parse('http://localhost/items/missing')),
        );

        expect(response.statusCode, 404);
      });
    });

    test('POST creates recipe', () async {
      await _withRepository((repository, directory) async {
        final response = await buildHandler(repository)(
          Request(
            'POST',
            Uri.parse('http://localhost/items'),
            body: jsonEncode(_sample().toJson()),
            headers: {'content-type': 'application/json'},
          ),
        );

        expect(response.statusCode, 201);
        expect(await repository.loadAll(), hasLength(1));
      });
    });

    test('invalid POST returns 400', () async {
      await _withRepository((repository, directory) async {
        final response = await buildHandler(repository)(
          Request('POST', Uri.parse('http://localhost/items'), body: '{}'),
        );

        expect(response.statusCode, 400);
      });
    });

    test('duplicate POST returns 409', () async {
      await _withRepository((repository, directory) async {
        await repository.add(_sample());

        final response = await buildHandler(repository)(
          Request(
            'POST',
            Uri.parse('http://localhost/items'),
            body: jsonEncode(_sample().toJson()),
          ),
        );

        expect(response.statusCode, 409);
      });
    });
  });
}
