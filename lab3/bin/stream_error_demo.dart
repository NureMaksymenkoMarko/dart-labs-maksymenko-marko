import 'dart:async';

Future<void> main() async {
  final stream = Stream<int>.fromIterable([1, 2, 3]);
  try {
    await for (final n in stream.map((n) {
      if (n == 2) throw StateError('Помилка всередині потоку');
      return n;
    })) {
      print('await for: $n');
    }
  } catch (error) {
    print('await for перервано помилкою: $error');
  }

  final controller = StreamController<int>();
  final seen = <int>[];
  final sub = controller.stream.listen(
    seen.add,
    onError: (Object error) => print('listen отримав помилку: $error'),
    cancelOnError: false,
  );
  controller.add(1);
  controller.addError(StateError('Помилка між подіями'));
  controller.add(3);
  await controller.close();
  print('listen продовжив після помилки: $seen');
  await sub.cancel();

  final single = Stream<int>.fromIterable([1]);
  print('Перше читання single: ${await single.toList()}');
  try {
    print('Друге читання single: ${await single.toList()}');
  } catch (error) {
    print('Повторна підписка відхилена: $error');
  }
  final broad = Stream<int>.fromIterable([1, 2]).asBroadcastStream();
  // Each subscription is explicitly canceled via the resulting Future completion.
  print('Broadcast 1: ${await broad.toList()}');
  // Broadcast streams may already be done when subscribed again; use a controller
  // for a true simultaneous two-listener broadcast demonstration.
  final broadcast = StreamController<int>.broadcast();
  final a = <int>[];
  final b = <int>[];
  final first = broadcast.stream.listen(a.add);
  final second = broadcast.stream.listen(b.add);
  broadcast.add(7);
  await Future<void>.delayed(Duration.zero);
  await first.cancel();
  await second.cancel();
  await broadcast.close();
  print('Broadcast subscribers: $a / $b');
}
