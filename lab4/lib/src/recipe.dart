/// Одиниці вимірювання інгредієнтів.
enum Unit {
  /// Грами.
  gram,

  /// Кілограми.
  kilogram,

  /// Мілілітри.
  milliliter,

  /// Літри.
  liter,

  /// Штуки.
  piece,
}

/// Рівень складності приготування.
enum Difficulty {
  /// Легкий.
  easy,

  /// Середній.
  medium,

  /// Складний.
  hard,
}

/// Інгредієнт рецепта.
final class Ingredient {
  /// Створює інгредієнт із перевіркою даних.
  Ingredient(this.name, this.quantity, this.unit) {
    if (name.trim().isEmpty || !quantity.isFinite || quantity <= 0) {
      throw ArgumentError('Некоректний інгредієнт');
    }
  }

  /// Назва інгредієнта.
  final String name;

  /// Кількість інгредієнта.
  final double quantity;

  /// Одиниця вимірювання.
  final Unit unit;

  /// Відновлює інгредієнт із JSON.
  factory Ingredient.fromJson(Map<String, Object?> json) {
    try {
      return Ingredient(
        json['name'] as String,
        (json['quantity'] as num).toDouble(),
        Unit.values.byName(json['unit'] as String),
      );
    } on TypeError {
      throw const FormatException('Некоректні типи інгредієнта');
    } on ArgumentError {
      throw const FormatException('Некоректні дані інгредієнта');
    }
  }

  /// Перетворює інгредієнт на JSON.
  Map<String, Object?> toJson() => {
    'name': name,
    'quantity': quantity,
    'unit': unit.name,
  };
}

/// Незмінна модель рецепта.
final class Recipe {
  /// Створює рецепт із перевіркою даних.
  Recipe({
    required this.title,
    required this.cuisine,
    required this.minutes,
    required this.difficulty,
    required List<Ingredient> ingredients,
    required this.addedAt,
  }) : ingredients = List.unmodifiable(ingredients) {
    if (title.trim().isEmpty || cuisine.trim().isEmpty) {
      throw ArgumentError('Назва та кухня обов’язкові');
    }
    if (minutes < 1 || minutes > maxMinutes || ingredients.isEmpty) {
      throw ArgumentError('Некоректний час або перелік інгредієнтів');
    }
  }

  /// Максимальна тривалість приготування.
  static const maxMinutes = 360;

  /// Назва рецепта.
  final String title;

  /// Кухня.
  final String cuisine;

  /// Час приготування у хвилинах.
  final int minutes;

  /// Складність.
  final Difficulty difficulty;

  /// Незмінний перелік інгредієнтів.
  final List<Ingredient> ingredients;

  /// Дата додавання.
  final DateTime addedAt;

  /// Унікальний ідентифікатор рецепта.
  String get id => '${cuisine.toLowerCase()}:${title.toLowerCase()}';

  /// Відновлює рецепт із JSON.
  factory Recipe.fromJson(Map<String, Object?> json) {
    try {
      final rawIngredients = json['ingredients'] as List<Object?>;

      return Recipe(
        title: json['title'] as String,
        cuisine: json['cuisine'] as String,
        minutes: json['minutes'] as int,
        difficulty: Difficulty.values.byName(json['difficulty'] as String),
        ingredients: rawIngredients
            .map((item) => Ingredient.fromJson(item as Map<String, Object?>))
            .toList(),
        addedAt: DateTime.parse(json['addedAt'] as String),
      );
    } on TypeError {
      throw const FormatException('Некоректні типи рецепта');
    } on ArgumentError {
      throw const FormatException('Некоректні дані рецепта');
    }
  }

  /// Перетворює рецепт на JSON.
  Map<String, Object?> toJson() => {
    'title': title,
    'cuisine': cuisine,
    'minutes': minutes,
    'difficulty': difficulty.name,
    'ingredients': ingredients.map((item) => item.toJson()).toList(),
    'addedAt': addedAt.toIso8601String(),
  };
}
