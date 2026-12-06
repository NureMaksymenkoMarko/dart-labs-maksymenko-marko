import 'package:lab2/lab2.dart';

/// Запуск демонстрації всіх можливостей лабораторної №2.
void main() {
  const lines = [
  'Борщ;українська;95;середньо;буряк:300г|капуста:400г;2026-09-05',
  'Вареники;українська;80;середньо;борошно:400г|картопля:600г;2026-09-06',
  'Сирники;українська;30;легко;сир:400г|яйце:2шт;2026-09-07',
  'Деруни;українська;40;легко;картопля:700г|цибуля:100г;2026-09-08',
  'Паста Карбонара;італійська;25;середньо;паста:300г|бекон:150г;2026-09-09',
  'Піца Маргарита;італійська;75;середньо;борошно:500г|сир:220г;2026-09-10',
  'Ризото;італійська;45;складно;рис:250г|гриби:200г;2026-09-11',
  'Салат Капрезе;італійська;15;легко;томат:300г|сир:200г;2026-09-12',
  'Рамен;японська;110;складно;локшина:250г|вода:1л;2026-09-13',
  'Суші;японська;70;складно;рис:300г|риба:180г;2026-09-14',
  'Місо суп;японська;20;легко;вода:800мл|тофу:200г;2026-09-15',
  'Тако;мексиканська;35;легко;тортилья:4шт|мясо:250г;2026-09-16',
  'Кесадилья;мексиканська;25;легко;тортилья:2шт|сир:180г;2026-09-17',
  'Чилі;мексиканська;85;середньо;квасоля:300г|мясо:250г;2026-09-18',
  'Гуакамоле;мексиканська;15;легко;авокадо:2шт|томат:120г;2026-09-19',
  'Без поля;українська;30;легко;сир:100г',
  'Не число;італійська;хвилини;легко;томат:100г;2026-09-20',
  'Не дата;японська;30;легко;рис:150г;не-дата',
  'Не інгредієнт;мексиканська;25;легко;сир-без-кількості;2026-09-21',
  'Не діапазон;італійська;999;легко;сир:100г;2026-09-22',
  ];

  final store = Repository<Recipe>();
  var rejected = 0;
  for (final line in lines) {
    try {
      store.add(Recipe.fromCsv(line));
    } on FormatException catch (error) {
      rejected++;
      print('Відхилено рядок: ' + error.message);
    } on ArgumentError catch (error) {
      rejected++;
      print('Відхилено рядок: ' + error.message.toString());
    }
  }

  final recipes = store.all.toList();
  final (count, mean) = stats(recipes);
  print('Збережено рецептів: ' + count.toString());
  print('Відхилено: ' + rejected.toString());
  print('Середній час: ' + mean.toStringAsFixed(1) + ' хв');
  for (final group in recipes.byCuisine().entries) {
    print(group.key + ': ' + group.value.length.toString());
  }

  final original = Recipe.fromCsv(lines.first);
  final same = Recipe.fromCsv(lines.first);
  print('Порівняння за значенням: ' + (original == same).toString());
  print('Set з двох однакових рецептів: ' +
      <Recipe>{original, same}.length.toString());

  final ingredient1 = Ingredient.cached('сир', 200, Unit.gram);
  final ingredient2 = Ingredient.cached('сир', 200, Unit.gram);
  print('Фабричне кешування (identical): ' +
      identical(ingredient1, ingredient2).toString());

  final preview = RecipePreview(original.title, original.minutes);
  print('Первинний конструктор: ' + preview.toString());
  final found = store.findById(original.id);
  print('Пошук у Repository: ' + (found?.title ?? 'не знайдено'));
  print('Фільтр швидких: ' +
      store.where((recipe) => recipe.isQuick).length.toString());

  for (final state in <RecipeState>[
    const DraftState(), const ReadyState(), const CookedState(),
  ]) {
    print('Стан: ' + state.describe() + ' / ' + stateLabel(state));
  }

  final when = DateTime.utc(2026, 11, 9);
  final events = <RecipeEvent>[
    AddedEvent(original.id, when),
    RemovedEvent(original.id, when),
  ];
  for (final event in events) {
    if (event is AuditMixin) {
      print(event.auditLine);
    }
  }

  print('Порада: ' + advice(recipes.last));
  print('Складність рамену: ' + Difficulty.hard.label +
      ', коефіцієнт ' + Difficulty.hard.weight.toString());
}
