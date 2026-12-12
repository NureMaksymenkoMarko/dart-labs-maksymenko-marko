import 'package:lab2/lab2.dart';
import 'package:lab3/lab3.dart';
import 'package:test/test.dart';

Recipe sample(String name) =>
    Recipe.fromCsv('$name;українська;30;легко;сир:400г|яйце:2шт;2026-09-07');

void main() {
  late AsyncRecipeRepository repo;
  late Recipe recipe;

  setUp(() {
    repo = AsyncRecipeRepository(delay: Duration.zero);
    recipe = sample('Сирники');
  });

  group('Асинхронне сховище', () {
    test('save + load повертають той самий рецепт', () async {
      await repo.save(recipe);
      expect(await repo.load(recipe.id), equals(recipe));
    });

    test('відсутній рецепт повертає null', () async {
      expect(await repo.load('unknown'), isNull);
    });

    test('delete повертає true лише для наявного рецепта', () async {
      await repo.save(recipe);
      expect(await repo.delete(recipe.id), isTrue);
      expect(await repo.delete(recipe.id), isFalse);
      expect(await repo.load(recipe.id), isNull);
    });

    test('save замінює запис із таким самим id', () async {
      await repo.save(recipe);
      final replacement = Recipe.fromCsv(
        'Сирники;українська;50;легко;сир:500г|яйце:2шт;2026-09-07',
      );
      await repo.save(replacement);
      expect((await repo.loadAll()).length, 1);
      expect((await repo.load(recipe.id))?.minutes, 50);
    });

    test('loadAll віддає незмінний snapshot', () async {
      await repo.save(recipe);
      final list = await repo.loadAll();
      expect(() => list.clear(), throwsUnsupportedError);
    });
  });

  group('Потоки', () {
    test('async* лінивий до першої підписки', () async {
      await repo.save(recipe);
      var started = false;
      final stream = repo.watchAll(
        interval: Duration.zero,
        onStart: () => started = true,
      );
      expect(started, isFalse);
      await expectLater(stream, emitsInOrder([recipe, emitsDone]));
      expect(started, isTrue);
    });

    test('watchAll зберігає порядок додавання', () async {
      final second = sample('Деруни');
      await repo.save(recipe);
      await repo.save(second);
      await expectLater(
        repo.watchAll(interval: Duration.zero),
        emitsInOrder([recipe, second, emitsDone]),
      );
    });

    test('контролер зберігає події до підписки і передає помилку', () async {
      final events = RecipeEvents();
      events.add(RecipeSaved(recipe.id));
      events.addError(StateError('test error'));
      events.add(RecipeDeleted(recipe.id));
      final expectation = expectLater(
        events.stream,
        emitsInOrder([
          isA<RecipeSaved>(),
          emitsError(isA<StateError>()),
          isA<RecipeDeleted>(),
          emitsDone,
        ]),
      );
      await events.close();
      await expectation;
    });

    test('потоковий конвеєр where/map/take', () async {
      final events = Stream<RecipeChange>.fromIterable([
        RecipeSaved('a'),
        RecipeDeleted('a'),
        RecipeSaved('b'),
      ]);
      final ids = await events
          .where((e) => e is RecipeSaved)
          .map((e) => e.recipeId)
          .take(2)
          .toList();
      expect(ids, ['a', 'b']);
    });
  });

  group('Future / Isolate', () {
    test('помилка асинхронної операції обробляється', () async {
      await expectLater(
        fetchRecipe('X', delay: Duration.zero, fail: true),
        throwsA(isA<StateError>()),
      );
    });

    test('Future.wait зберігає порядок результатів', () async {
      final values = await Future.wait([
        fetchRecipe('a', delay: const Duration(milliseconds: 2)),
        fetchRecipe('b', delay: Duration.zero),
      ]);
      expect(values, ['a', 'b']);
    });

    test('важке обчислення однакове в обох ізолятах', () async {
      final result = await compareIsolate(1000);
      expect(result.directCount, 168);
      expect(result.isolateCount, result.directCount);
    });

    test('глобальна змінна ізолята не змінює головну', () async {
      expect(await changeIsolateGlobal(), 42);
      expect(isolateCounter, 0);
    });
  });
}
