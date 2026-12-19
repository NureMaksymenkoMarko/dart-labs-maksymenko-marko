import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'recipe.dart';
import 'repository.dart';

const _headers = {'content-type': 'application/json; charset=utf-8'};

Response _json(int status, Object? body) =>
    Response(status, body: jsonEncode(body), headers: _headers);

Map<String, Object?> _recipeJson(Recipe recipe) => {
  'id': recipe.id,
  ...recipe.toJson(),
};

/// Створює HTTP-обробник сервісу рецептів.
Handler buildHandler(RecipeRepository repository) {
  final router = Router();

  router.get('/items', (Request request) async {
    final query = request.url.queryParameters;
    final cuisine = query['cuisine'];
    final rawMinutes = query['maxMinutes'];
    final minutes = rawMinutes == null ? null : int.tryParse(rawMinutes);

    if (rawMinutes != null && (minutes == null || minutes <= 0)) {
      return _json(400, {'error': 'Invalid maxMinutes'});
    }

    final recipes = (await repository.loadAll()).where((recipe) {
      return (cuisine == null ||
              recipe.cuisine.toLowerCase() == cuisine.toLowerCase()) &&
          (minutes == null || recipe.minutes <= minutes);
    });

    return _json(200, recipes.map(_recipeJson).toList());
  });

  router.get('/items/<id>', (Request request, String id) async {
    final recipe = await repository.findById(id);

    if (recipe == null) {
      return _json(404, {'error': 'Recipe not found'});
    }

    return _json(200, _recipeJson(recipe));
  });

  router.post('/items', (Request request) async {
    try {
      final recipe = decodeRecipe(jsonDecode(await request.readAsString()));

      await repository.add(recipe);

      return _json(201, _recipeJson(recipe));
    } on FormatException catch (error) {
      return _json(400, {'error': error.message});
    } on ArgumentError {
      return _json(400, {'error': 'Invalid recipe'});
    } on StateError {
      return _json(409, {'error': 'Recipe already exists'});
    }
  });

  Future<Response> safeHandler(Request request) async {
    try {
      final response = await router.call(request);

      if (response.statusCode == 404 &&
          response.headers['content-type'] != _headers['content-type']) {
        return _json(404, {'error': 'Route not found'});
      }

      return response;
    } on FileSystemException {
      return _json(500, {'error': 'Storage failure'});
    } on FormatException {
      return _json(500, {'error': 'Invalid stored data'});
    }
  }

  return const Pipeline().addMiddleware(logRequests()).addHandler(safeHandler);
}
