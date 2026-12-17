import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:module_control_2/main.dart';
import 'package:module_control_2/notes/note.dart';
import 'package:module_control_2/notes/notes_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

// У widget-тестах сховище синхронізується в пам’яті.
// Справжній запис JSON перевіряє notes_test.dart у тимчасовій папці.
class _TestNotes implements NotesRepository {
  final _items = <String, Note>{};
  bool broken = false;

  @override
  Future<void> save(Note note) async {
    _items[note.id] = note;
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
  }

  @override
  Future<List<Note>> load() async {
    if (broken) throw const NotesException('Файл notes.json пошкоджено.');
    return _items.values.toList();
  }
}

void main() {
  late _TestNotes notes;
  late SharedPreferences prefs;
  late MockClient client;
  var requests = 0;

  setUp(() async {
    notes = _TestNotes();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    requests = 0;
    client = MockClient((_) async {
      requests++;
      return http.Response('[]', 200);
    });
  });

  Future<void> openNotes(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ModuleApp(prefs: prefs, notes: notes, client: client),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Нотатки'));
    await tester.pumpAndSettle();
    expect(requests, 0);
  }

  testWidgets('Нотатка проходить створення, редагування і видалення', (
    tester,
  ) async {
    await openNotes(tester);
    await tester.tap(find.text('Додати'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Зберегти'));
    await tester.pumpAndSettle();
    expect(find.text('Введіть заголовок.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'План');
    await tester.enterText(find.byType(TextField).last, 'Прочитати розділ');
    await tester.tap(find.text('Зберегти'));
    await tester.pumpAndSettle();
    final id = (await notes.load()).single.id;
    await tester.tap(find.text('План'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'План на завтра');
    await tester.tap(find.text('Зберегти'));
    await tester.pumpAndSettle();
    expect((await notes.load()).single.id, id);
    expect(find.text('План на завтра'), findsOneWidget);
    await tester.tap(find.byTooltip('Видалити нотатку'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Видалити'));
    await tester.pumpAndSettle();
    expect(find.text('Нотаток ще немає'), findsOneWidget);
  });

  testWidgets('Помилка файлу, повтор і перемикання вкладок без зайвих GET', (
    tester,
  ) async {
    notes.broken = true;
    await openNotes(tester);
    expect(find.textContaining('пошкоджено'), findsOneWidget);
    notes.broken = false;
    await tester.tap(find.text('Повторити'));
    await tester.pumpAndSettle();
    expect(find.text('Нотаток ще немає'), findsOneWidget);
    for (final label in ['Люди', 'Пошук', 'Люди']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(requests, 1);
    expect(find.text('Список порожній'), findsOneWidget);
  });
}
