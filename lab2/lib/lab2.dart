import 'dart:collection';

/// Одиниці вимірювання з конструктором, полями та методом.
enum Unit {
  gram('г', 1), kilogram('кг', 1000), milliliter('мл', 1),
  liter('л', 1000), piece('шт', 1);
  const Unit(this.symbol, this.factor);
  final String symbol;
  final double factor;
  double normalize(double value) => value * factor;
  static Unit parse(String symbol) => values.firstWhere(
    (u) => u.symbol == symbol,
    orElse: () => throw FormatException('Одиниця: ' + symbol),
  );
}

/// Рівні складності.
enum Difficulty {
  easy('легко', 1), medium('середньо', 2), hard('складно', 3);
  const Difficulty(this.label, this.weight);
  final String label;
  final int weight;
  bool get needsExperience => weight >= 3;
  static Difficulty parse(String text) => values.firstWhere(
    (d) => d.label == text,
    orElse: () => throw FormatException('Складність: ' + text),
  );
}

/// Стандартний інтерфейс для узагальненого сховища.
abstract interface class Identifiable {
  /// Унікальний ідентифікатор.
  String get id;
}

/// Інгредієнт: незмінні поля й генеративний конструктор.
final class Ingredient {
  /// Створює інгредієнт.
  const Ingredient(this.name, this.quantity, this.unit);
  /// Назва.
  final String name;
  /// Кількість.
  final double quantity;
  /// Одиниця вимірювання.
  final Unit unit;
  /// Кеш екземплярів для незмінних інгредієнтів.
  static final Map<String, Ingredient> _cache = {};
  /// Фабрика повертає раніше створений екземпляр за однаковим ключем.
  factory Ingredient.cached(String name, double quantity, Unit unit) {
    final key = [name, quantity, unit.name].join('|');
    return _cache.putIfAbsent(key, () => Ingredient(name, quantity, unit));
  }
  /// Нормалізована кількість.
  double get baseQuantity => unit.normalize(quantity);
  @override
  bool operator ==(Object other) => other is Ingredient &&
      name == other.name && quantity == other.quantity && unit == other.unit;
  @override
  int get hashCode => Object.hash(name, quantity, unit);
  @override
  String toString() => name + ': ' + quantity.toString() + unit.symbol;
}

/// Незмінна сутність предметної області.
final class Recipe implements Identifiable {
  /// Генеративний конструктор із перевіркою інваріантів.
  Recipe({
    required this.title,
    required this.cuisine,
    required this.minutes,
    required this.difficulty,
    required List<Ingredient> ingredients,
    required this.addedAt,
  }) : ingredients = List.unmodifiable(ingredients) {
    if (title.trim().isEmpty || cuisine.trim().isEmpty) {
      throw ArgumentError('Порожня назва або кухня');
    }
    if (minutes < 1 || minutes > 360 || ingredients.isEmpty ||
        ingredients.any((item) => item.quantity <= 0)) {
      throw ArgumentError('Некоректний час або інгредієнти');
    }
  }

  /// Іменований конструктор розбирає CSV-подібний рядок із ЛР №1.
  Recipe.fromCsv(String line) : this._parsed(_parseCsv(line));
  Recipe._parsed(_Data data) : this(
    title: data.title, cuisine: data.cuisine, minutes: data.minutes,
    difficulty: data.difficulty, ingredients: data.ingredients,
    addedAt: data.date,
  );

  /// Назва рецепта.
  final String title;
  /// Категорія кухні.
  final String cuisine;
  /// Тривалість у хвилинах.
  final int minutes;
  /// Рівень складності.
  final Difficulty difficulty;
  /// Незмінний список інгредієнтів.
  final List<Ingredient> ingredients;
  /// Дата додавання.
  final DateTime addedAt;

  @override
  String get id => cuisine.toLowerCase() + ':' + title.toLowerCase();
  /// Обчислювана ознака швидкого рецепта.
  bool get isQuick => minutes <= 60;
  /// Обчислювана кількість інгредієнтів.
  int get ingredientCount => ingredients.length;

  @override
  bool operator ==(Object other) {
    if (other is! Recipe) {
      return false;
    }
    if (title != other.title || cuisine != other.cuisine ||
        minutes != other.minutes || difficulty != other.difficulty ||
        addedAt != other.addedAt ||
        ingredients.length != other.ingredients.length) {
      return false;
    }
    for (var i = 0; i < ingredients.length; i++) {
      if (ingredients[i] != other.ingredients[i]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    title, cuisine, minutes, difficulty, addedAt, Object.hashAll(ingredients),
  );
  @override
  String toString() =>
      title + ' (' + cuisine + '; ' + minutes.toString() + ' хв)';
}

typedef _Data = ({
  String title, String cuisine, int minutes, Difficulty difficulty,
  List<Ingredient> ingredients, DateTime date,
});
final _ingredientRegex = RegExp(
  r'^(?<name>[А-Яа-яІіЇїЄєҐґA-Za-z][А-Яа-яІіЇїЄєҐґA-Za-z0-9 -]*):(?<amount>\d+(?:[.,]\d+)?)(?<unit>г|кг|мл|л|шт)$',
);
String _dateString(DateTime d) =>
    d.year.toString().padLeft(4, '0') + '-' +
    d.month.toString().padLeft(2, '0') + '-' +
    d.day.toString().padLeft(2, '0');
_Data _parseCsv(String line) {
  final fields = line.split(';');
  if (fields.length != 6) {
    throw FormatException('Очікується 6 полів', line);
  }
  final minutes = int.tryParse(fields[2]);
  final date = DateTime.tryParse(fields[5]);
  if (minutes == null || date == null ||
      _dateString(date) != fields[5]) {
    throw FormatException('Неправильний час або дата', line);
  }
  final ingredients = <Ingredient>[];
  for (final text in fields[4].split('|')) {
    final match = _ingredientRegex.firstMatch(text.trim());
    if (match == null) {
      throw FormatException('Інгредієнт', text);
    }
    final quantity = double.tryParse(
      (match.namedGroup('amount') ?? '').replaceAll(',', '.'),
    );
    if (quantity == null) {
      throw FormatException('Кількість', text);
    }
    ingredients.add(Ingredient.cached(
      match.namedGroup('name') ?? '', quantity,
      Unit.parse(match.namedGroup('unit') ?? ''),
    ));
  }
  return (
    title: fields[0].trim(), cuisine: fields[1].trim(), minutes: minutes,
    difficulty: Difficulty.parse(fields[3].trim()),
    ingredients: ingredients, date: date,
  );
}

/// Первинний конструктор Dart 3.13 (спрощена проєкція Recipe).
final class RecipePreview(final String title, final int minutes) {
  /// Обчислювана ознака.
  bool get isQuick => minutes <= 60;
  @override
  String toString() => title + ': ' + minutes.toString() + ' хв';
}

/// Узагальнене сховище з обмеженням T extends Identifiable.
final class Repository<T extends Identifiable> {
  final Map<String, T> _items = {};
  /// Додає запис.
  void add(T item) => _items[item.id] = item;
  /// Шукає запис.
  T? findById(String id) => _items[id];
  /// Фільтрує записи.
  Iterable<T> where(bool Function(T) predicate) =>
      _items.values.where(predicate);
  /// Всі записи в порядку додавання.
  Iterable<T> get all => UnmodifiableListView(_items.values.toList());
  /// Кількість записів.
  int get length => _items.length;
}

/// Запечатана ієрархія життєвих станів рецепта.
sealed class RecipeState {
  /// Базовий конструктор.
  const RecipeState();
  /// Поліморфний опис.
  String describe();
}

/// Початковий стан.
final class DraftState extends RecipeState {
  /// Конструктор.
  const DraftState();
  @override
  String describe() => 'Чернетка';
}

/// Підтверджений стан.
final class ReadyState extends RecipeState {
  /// Конструктор.
  const ReadyState();
  @override
  String describe() => 'Готовий';
}

/// Завершений стан.
final class CookedState extends RecipeState {
  /// Конструктор.
  const CookedState();
  @override
  String describe() => 'Приготований';
}

/// Вичерпний switch без default.
String stateLabel(RecipeState state) => switch (state) {
  DraftState() => 'DRAFT',
  ReadyState() => 'READY',
  CookedState() => 'COOKED',
};

/// Спільна основа для різних аудиторських подій.
abstract class RecipeEvent {
  /// Ініціалізує подію.
  const RecipeEvent(this.recipeId, this.time);
  /// Ідентифікатор.
  final String recipeId;
  /// Час.
  final DateTime time;
  /// Поліморфний метод.
  String describe();
}

/// Домішка з обмеженням on, доступна двом підтипам.
mixin AuditMixin on RecipeEvent {
  /// Уніфікований рядок аудиту.
  String get auditLine =>
      time.toIso8601String() + ' [' + recipeId + '] ' + describe();
}

/// Запис додавання.
final class AddedEvent extends RecipeEvent with AuditMixin {
  /// Створює подію.
  const AddedEvent(super.recipeId, super.time);
  @override
  String describe() => 'Додано';
}

/// Запис видалення.
final class RemovedEvent extends RecipeEvent with AuditMixin {
  /// Створює подію.
  const RemovedEvent(super.recipeId, super.time);
  @override
  String describe() => 'Видалено';
}

/// Розширення вбудованого типу Iterable.
extension RecipesExtension on Iterable<Recipe> {
  /// Середній час.
  double get averageMinutes {
    if (isEmpty) {
      return 0;
    }
    return fold<int>(0, (sum, r) => sum + r.minutes) / length;
  }
  /// Групування.
  Map<String, List<Recipe>> byCuisine() {
    final groups = <String, List<Recipe>>{};
    for (final r in this) {
      groups.putIfAbsent(r.cuisine, () => <Recipe>[]).add(r);
    }
    return groups;
  }
}

/// Повертає record із двома значеннями.
(int count, double average) stats(Iterable<Recipe> items) {
  final data = items.toList();
  return (data.length, data.averageMinutes);
}

/// Pattern matching з охоронцем when.
String advice(Recipe recipe) => switch (recipe) {
  Recipe(minutes: <= 20, difficulty: Difficulty.easy)
      when recipe.ingredientCount <= 3 => 'Швидкий простий рецепт',
  Recipe(difficulty: Difficulty.hard) => 'Потрібен досвід',
  _ => 'Звичайний рецепт',
};
