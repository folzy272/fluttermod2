import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:module_control_2/search/search_history_service.dart';
import 'package:module_control_2/search/search_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late SearchHistoryService history;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'other': 'залишити'});
    prefs = await SharedPreferences.getInstance();
    history = SearchHistoryService(prefs);
  });

  test('Порожні рядки ігноруються, зовнішні пробіли забираються', () async {
    await history.add('  ');
    await history.add('');
    await history.add('  Flutter  ');
    expect(history.getAll(), ['Flutter']);
  });
  test('Повтор піднімається на початок без дубліката', () async {
    for (final item in ['Київ', 'Львів', 'Київ']) {
      await history.add(item);
    }
    expect(history.getAll(), ['Київ', 'Львів']);
  });
  test('Після повторного читання залишаються 10 останніх запитів', () async {
    for (var i = 1; i <= 12; i++) {
      await history.add('Q$i');
    }
    await prefs.reload();
    final restored = SearchHistoryService(prefs);
    expect(restored.getAll(), List.generate(10, (i) => 'Q${12 - i}'));
  });
  test('remove та clear не видаляють сторонні дані', () async {
    await history.add('A');
    await history.add('B');
    await history.remove(' A ');
    await history.remove('C');
    expect(history.getAll(), ['B']);
    await history.clear();
    expect(history.getAll(), isEmpty);
    expect(prefs.getString('other'), 'залишити');
  });
  testWidgets('Після введення запит з’являється саме у списку', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SearchScreen(service: history)),
      ),
    );
    final field = find.byKey(const Key('searchInput'));
    await tester.enterText(field, ' Flutter ');
    await tester.tap(find.byKey(const Key('searchButton')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.widgetWithText(ListTile, 'Flutter'), findsOneWidget);
    expect(find.text('Історія порожня'), findsNothing);
  });
  testWidgets('Клавіатура додає запит, кнопка видаляє його', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SearchScreen(service: history)),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Dart');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Dart'), findsOneWidget);
    await tester.tap(find.byTooltip('Видалити запит'));
    await tester.pumpAndSettle();
    expect(find.text('Dart'), findsNothing);
    expect(find.text('Історія порожня'), findsOneWidget);
  });
}
