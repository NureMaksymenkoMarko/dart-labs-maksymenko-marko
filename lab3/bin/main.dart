import 'dart:async';

import 'package:lab2/lab2.dart';
import 'package:lab3/lab3.dart';

Future<void> main() async {
  print('ЛР №3 — Рецепти й списки покупок (варіант 13)');
  final repo = AsyncRecipeRepository();
  final recipe = Recipe.fromCsv(
    'Сирники;українська;30;легко;сир:400г|яйце:2шт;2026-09-07',
  );
  final another = Recipe.fromCsv(
    'Деруни;українська;40;легко;картопля:700г|цибуля:100г;2026-09-08',
  );

  // Correctly awaited storage operations.
  await repo.save(recipe);
  await repo.save(another);
  print('Завантажено: ${(await repo.load(recipe.id))?.title}');

  // Forgot-await demonstration without violating analyzer lints.
  final pending = repo.save(recipe);
  print('Без await: операцію запущено, але вона ще може тривати');
  await pending;
  print('З await: збереження гарантовано завершилося');

  final timings = await compareAsync();
  print('3 x 500 мс послідовно: ${timings.sequentialMs} мс');
  print('3 x 500 мс одночасно: ${timings.parallelMs} мс');

  try {
    await Future.wait([
      fetchRecipe('Борщ', delay: Duration.zero),
      fetchRecipe('Помилка', delay: Duration.zero, fail: true),
      fetchRecipe('Деруни', delay: Duration.zero),
    ]);
  } on StateError catch (error) {
    print('Future.wait: отримано першу помилку: $error');
  }

  try {
    await [
      fetchRecipe('Борщ', delay: Duration.zero),
      fetchRecipe('Помилка', delay: Duration.zero, fail: true),
      fetchRecipe('Деруни', delay: Duration.zero),
    ].wait;
  } on ParallelWaitError<List<String?>, List<AsyncError?>> catch (error) {
    print('.wait: часткові результати ${error.values}');
    print('.wait: помилки за позиціями ${error.errors}');
  }

  var started = false;
  final stream = repo.watchAll(
    interval: const Duration(milliseconds: 5),
    onStart: () {
      started = true;
      print('async* почав виконуватися після підписки');
    },
  );
  print('До підписки async*: started=$started');
  await for (final item in stream) {
    print('await for: ${item.title}');
  }

  final events = RecipeEvents();
  events.add(RecipeSaved(recipe.id));
  events.add(RecipeSaved(another.id));
  events.add(RecipeDeleted(another.id));
  final received = <RecipeChange>[];
  final subscription = events.stream.listen(
    (event) {
      received.add(event);
      print('listen: ${event.runtimeType} ${event.recipeId}');
    },
    onError: (Object error) => print('listen error: $error'),
    cancelOnError: false,
  );
  events.addError(StateError('Демонстраційна помилка потоку'));
  await Future<void>.delayed(const Duration(milliseconds: 10));
  print('Отримано подій: ${received.length}');
  await events.close();
  await subscription.cancel();

  final filtered =
      Stream<RecipeChange>.fromIterable([
            RecipeSaved(recipe.id),
            RecipeDeleted(another.id),
            RecipeSaved(another.id),
          ])
          .where((event) => event is RecipeSaved)
          .map((event) => event.recipeId)
          .take(2);
  print('where/map/take: ${await filtered.toList()}');

  final cpu = await compareIsolate(120000);
  print(
    'Primes main/isolate: ${cpu.directCount}/${cpu.isolateCount}; '
    'час ${cpu.directMs}/${cpu.isolateMs} мс',
  );
  final workerCounter = await changeIsolateGlobal();
  print('Глобальна змінна: worker=$workerCounter, main=$isolateCounter');
  print('Видалення: ${await repo.delete(another.id)}');
}
