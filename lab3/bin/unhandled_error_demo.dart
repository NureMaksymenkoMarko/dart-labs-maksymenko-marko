import 'dart:async';

import 'package:lab3/lab3.dart';

// Run separately: this process intentionally terminates with an unhandled error.
Future<void> main() async {
  try {
    // Here the Future is captured, but NOT awaited inside try/catch.
    final pending = fetchRecipe(
      'Помилка',
      delay: const Duration(milliseconds: 20),
      fail: true,
    );
    print('try/catch завершився до асинхронної помилки');
    // Keep the Future referenced to satisfy lints, but attach no error handler.
    unawaited(pending);
  } catch (error) {
    print('Це повідомлення не повинно з’явитися: $error');
  }
  await Future<void>.delayed(const Duration(milliseconds: 100));
}
