import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:module_control_2/notes/note.dart';
import 'package:module_control_2/notes/notes_repository.dart';

void main() {
  late Directory folder;
  late File file;
  late NotesRepository repository;
  Note note(String id, {String title = 'План', int hour = 12}) => Note(
    id: id,
    title: title,
    body: 'Рядок 1\nРядок 2',
    updatedAt: DateTime.utc(2026, 12, 1, hour),
  );

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('notes_test_');
    file = File.fromUri(folder.uri.resolve('notes.json'));
    repository = NotesRepository(directory: () async => folder);
  });
  tearDown(() => folder.delete(recursive: true));

  test('Відсутній файл дає порожній список', () async {
    expect(await repository.load(), isEmpty);
    expect(await file.exists(), isFalse);
  });
  test('Нотатка з кирилицею і датою відновлюється з JSON', () async {
    final original = note('1');
    await repository.save(original);
    final data = jsonDecode(await file.readAsString()) as List;
    expect(data.single, original.toJson());
    final reopened = NotesRepository(directory: () async => folder);
    expect((await reopened.load()).single.toJson(), original.toJson());
  });
  test('Оновлення за id не дублює запис і змінює порядок', () async {
    await repository.save(note('A'));
    await repository.save(note('B', hour: 13));
    await repository.save(note('A', title: 'Зміни', hour: 14));
    final result = await repository.load();
    expect(result.map((e) => e.id), ['A', 'B']);
    expect(result.first.title, 'Зміни');
  });
  test('Видалення є вибірковим і повторюваним', () async {
    await repository.save(note('1'));
    await repository.save(note('2'));
    await repository.delete('2');
    await repository.delete('2');
    expect((await repository.load()).single.id, '1');
  });
  test('Пошкоджені дані не перезаписуються навіть під час save', () async {
    const broken = '[{"id":';
    await file.writeAsString(broken);
    final matcher = throwsA(
      isA<NotesException>().having(
        (e) => e.message,
        'пояснення',
        contains('пошкоджено'),
      ),
    );
    await expectLater(repository.load(), matcher);
    await expectLater(repository.save(note('1')), matcher);
    expect(await file.readAsString(), broken);
  });
  test('Некоректна структура, дата й дублікати id відхиляються', () async {
    final entry = note('1').toJson();
    for (final value in [
      {},
      [false],
      [entry, entry],
      [
        {...entry, 'updatedAt': 'invalid'},
      ],
    ]) {
      await file.writeAsString(jsonEncode(value));
      await expectLater(repository.load(), throwsA(isA<NotesException>()));
    }
  });
  test('Порожній заголовок не створює файлу', () async {
    await expectLater(
      repository.save(note('1', title: '  ')),
      throwsA(isA<NotesException>()),
    );
    expect(await file.exists(), isFalse);
  });
}
