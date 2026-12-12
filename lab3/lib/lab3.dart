import 'dart:async';
import 'dart:isolate';

import 'package:lab2/lab2.dart';

/// Simulated asynchronous storage for recipes from laboratory 2.
final class AsyncRecipeRepository {
  /// Creates storage with controllable delays for deterministic tests.
  AsyncRecipeRepository({this.delay = const Duration(milliseconds: 60)});

  /// Simulated IO latency.
  final Duration delay;
  final Map<String, Recipe> _recipes = {};

  /// Saves or replaces a recipe after simulated IO.
  Future<void> save(Recipe recipe) async {
    await Future<void>.delayed(delay);
    _recipes[recipe.id] = recipe;
  }

  /// Loads a recipe by identifier after simulated IO.
  Future<Recipe?> load(String id) async {
    await Future<void>.delayed(delay);
    return _recipes[id];
  }

  /// Loads all recipes using a defensive immutable list.
  Future<List<Recipe>> loadAll() async {
    await Future<void>.delayed(delay);
    return List<Recipe>.unmodifiable(_recipes.values);
  }

  /// Deletes a recipe and reports whether it existed.
  Future<bool> delete(String id) async {
    await Future<void>.delayed(delay);
    return _recipes.remove(id) != null;
  }

  /// Emits stored recipes lazily with an interval, on subscription only.
  Stream<Recipe> watchAll({
    Duration interval = const Duration(milliseconds: 100),
    void Function()? onStart,
  }) async* {
    onStart?.call();
    for (final recipe in _recipes.values.toList()) {
      await Future<void>.delayed(interval);
      yield recipe;
    }
  }
}

/// An auditable change in the recipe database.
sealed class RecipeChange {
  /// Creates an event with its recipe identifier.
  const RecipeChange(this.recipeId);

  /// Identifier of an affected recipe.
  final String recipeId;
}

/// A recipe was added to the repository.
final class RecipeSaved extends RecipeChange {
  /// Creates a saved notification.
  const RecipeSaved(super.recipeId);
}

/// A recipe was removed from the repository.
final class RecipeDeleted extends RecipeChange {
  /// Creates a deleted notification.
  const RecipeDeleted(super.recipeId);
}

/// Emits a configurable sequence of recipe events and errors.
final class RecipeEvents {
  final StreamController<RecipeChange> _controller =
      StreamController<RecipeChange>();

  /// Single-subscription stream (buffers events before first listener).
  Stream<RecipeChange> get stream => _controller.stream;

  /// Adds an event while the controller is open.
  void add(RecipeChange event) => _controller.add(event);

  /// Adds an error event while the controller is open.
  void addError(Object error) => _controller.addError(error);

  /// Closes the stream; listener should be installed before calling close.
  Future<void> close() => _controller.close();
}

/// Simulates a single asynchronous operation that can fail.
Future<String> fetchRecipe(
  String title, {
  Duration delay = const Duration(milliseconds: 500),
  bool fail = false,
}) async {
  await Future<void>.delayed(delay);
  if (fail) throw StateError('Не вдалося завантажити $title');
  return title;
}

/// Measures sequential and concurrent runs of three simulated IO operations.
Future<({int sequentialMs, int parallelMs})> compareAsync() async {
  const titles = ['Борщ', 'Сирники', 'Деруни'];
  final watch = Stopwatch()..start();
  for (final title in titles) {
    await fetchRecipe(title);
  }
  watch.stop();
  final sequential = watch.elapsedMilliseconds;
  watch
    ..reset()
    ..start();
  await Future.wait(titles.map((title) => fetchRecipe(title)));
  watch.stop();
  return (sequentialMs: sequential, parallelMs: watch.elapsedMilliseconds);
}

/// CPU-bound operation: counts primes up to [limit].
int countPrimes(int limit) {
  var count = 0;
  for (var n = 2; n <= limit; n++) {
    var prime = true;
    for (var divisor = 2; divisor * divisor <= n; divisor++) {
      if (n % divisor == 0) {
        prime = false;
        break;
      }
    }
    if (prime) count++;
  }
  return count;
}

/// Runs the same CPU-bound work on main and worker isolates.
Future<({int directMs, int isolateMs, int directCount, int isolateCount})>
compareIsolate(int limit) async {
  final watch = Stopwatch()..start();
  final direct = countPrimes(limit);
  watch.stop();
  final directMs = watch.elapsedMilliseconds;
  watch
    ..reset()
    ..start();
  final isolated = await Isolate.run(() => countPrimes(limit));
  watch.stop();
  return (
    directMs: directMs,
    isolateMs: watch.elapsedMilliseconds,
    directCount: direct,
    isolateCount: isolated,
  );
}

/// Demonstrates that globals are not shared between isolates.
int isolateCounter = 0;

/// Changes a global variable in a worker and returns its local value.
Future<int> changeIsolateGlobal() async {
  isolateCounter = 0;
  return Isolate.run(() {
    isolateCounter = 42;
    return isolateCounter;
  });
}
