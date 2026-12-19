import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lab4/lab4.dart';
import 'package:test/test.dart';

void main() {
  final sample = {
    'id': 1,
    'name': 'Pizza',
    'cuisine': 'Italian',
    'prepTimeMinutes': 20,
    'cookTimeMinutes': 15,
    'difficulty': 'Easy',
    'ingredients': ['Tomatoes', 'Cheese'],
  };

  test('maps HTTP response to remote recipe', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/recipes/1');
      return http.Response(jsonEncode(sample), 200);
    });
    addTearDown(client.close);

    final recipe = await fetchRemoteRecipe(1, client: client);

    expect(recipe.title, 'Pizza');
    expect(recipe.minutes, 35);
    expect(recipe.ingredients, ['Tomatoes', 'Cheese']);
  });

  test('handles HTTP error', () async {
    final client = MockClient((_) async => http.Response('Not found', 404));
    addTearDown(client.close);

    await expectLater(
      fetchRemoteRecipe(999, client: client),
      throwsA(
        isA<RemoteRecipeException>().having(
          (error) => error.kind,
          'kind',
          RemoteErrorKind.status,
        ),
      ),
    );
  });

  test('handles invalid JSON', () async {
    final client = MockClient((_) async => http.Response('broken JSON', 200));
    addTearDown(client.close);

    await expectLater(
      fetchRemoteRecipe(1, client: client),
      throwsA(
        isA<RemoteRecipeException>().having(
          (error) => error.kind,
          'kind',
          RemoteErrorKind.invalidBody,
        ),
      ),
    );
  });

  test('handles connection failure', () async {
    final client = MockClient(
      (_) async => throw http.ClientException('No connection'),
    );
    addTearDown(client.close);

    await expectLater(
      fetchRemoteRecipe(1, client: client),
      throwsA(
        isA<RemoteRecipeException>().having(
          (error) => error.kind,
          'kind',
          RemoteErrorKind.connection,
        ),
      ),
    );
  });
}
