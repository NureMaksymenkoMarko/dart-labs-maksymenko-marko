import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Рецепт, отриманий із зовнішнього API.
final class RemoteRecipe {
  /// Створює модель зовнішнього рецепта.
  RemoteRecipe({
    required this.id,
    required this.title,
    required this.cuisine,
    required this.minutes,
    required this.difficulty,
    required List<String> ingredients,
  }) : ingredients = List.unmodifiable(ingredients);

  /// Ідентифікатор у зовнішній системі.
  final int id;

  /// Назва рецепта.
  final String title;

  /// Кухня.
  final String cuisine;

  /// Загальний час підготовки і приготування.
  final int minutes;

  /// Складність.
  final String difficulty;

  /// Назви інгредієнтів без кількісних даних.
  final List<String> ingredients;

  /// Перетворює відповідь API на типізовану модель.
  factory RemoteRecipe.fromJson(Map<String, Object?> json) {
    try {
      return RemoteRecipe(
        id: json['id'] as int,
        title: json['name'] as String,
        cuisine: json['cuisine'] as String,
        minutes:
            (json['prepTimeMinutes'] as int) + (json['cookTimeMinutes'] as int),
        difficulty: json['difficulty'] as String,
        ingredients: (json['ingredients'] as List<Object?>)
            .map((item) => item as String)
            .toList(),
      );
    } on TypeError {
      throw const FormatException('Invalid remote recipe fields');
    }
  }
}

/// Категорії помилок мережевої взаємодії.
enum RemoteErrorKind {
  /// Помилка з'єднання або тайм-аут.
  connection,

  /// Неуспішний HTTP-статус.
  status,

  /// Некоректна відповідь сервера.
  invalidBody,
}

/// Помилка отримання зовнішнього рецепта.
final class RemoteRecipeException implements Exception {
  /// Створює типізовану помилку.
  const RemoteRecipeException(this.kind, this.message);

  /// Категорія помилки.
  final RemoteErrorKind kind;

  /// Опис помилки.
  final String message;

  @override
  String toString() => '${kind.name}: $message';
}

/// Отримує рецепт через HTTP GET.
Future<RemoteRecipe> fetchRemoteRecipe(int id, {http.Client? client}) async {
  final activeClient = client ?? http.Client();

  try {
    final response = await activeClient
        .get(Uri.https('dummyjson.com', '/recipes/$id'))
        .timeout(const Duration(seconds: 10));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw RemoteRecipeException(
        RemoteErrorKind.status,
        'HTTP ${response.statusCode}',
      );
    }

    final Object? json = jsonDecode(utf8.decode(response.bodyBytes));

    if (json is! Map<String, Object?>) {
      throw const FormatException('Expected JSON object');
    }

    return RemoteRecipe.fromJson(json);
  } on SocketException catch (error) {
    throw RemoteRecipeException(RemoteErrorKind.connection, error.toString());
  } on http.ClientException catch (error) {
    throw RemoteRecipeException(RemoteErrorKind.connection, error.toString());
  } on TimeoutException catch (error) {
    throw RemoteRecipeException(RemoteErrorKind.connection, error.toString());
  } on FormatException catch (error) {
    throw RemoteRecipeException(RemoteErrorKind.invalidBody, error.toString());
  } finally {
    if (client == null) {
      activeClient.close();
    }
  }
}
