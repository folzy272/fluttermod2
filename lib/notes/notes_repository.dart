import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'note.dart';

class NotesException implements Exception {
  const NotesException(this.message);
  final String message;
  @override
  String toString() => message;
}

class NotesRepository {
  NotesRepository({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _directory;

  Future<File> _file() async {
    final folder = await _directory();
    return File.fromUri(folder.uri.resolve('notes.json'));
  }

  Future<List<Note>> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return [];
      final data = jsonDecode(await file.readAsString());
      if (data is! List) throw const FormatException();
      final notes = <Note>[];
      final ids = <String>{};
      for (final row in data) {
        if (row is! Map<String, dynamic>) throw const FormatException();
        final note = Note.fromJson(row);
        if (!ids.add(note.id)) throw const FormatException();
        notes.add(note);
      }
      notes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return notes;
    } on FormatException {
      throw const NotesException(
        'Файл notes.json пошкоджено. Перевірте формат JSON у папці документів. '
        'Вміст файлу збережено без змін.',
      );
    } on Exception {
      throw const NotesException('Не вдалося прочитати файл нотаток.');
    }
  }

  Future<void> save(Note note) async {
    if (note.id.trim().isEmpty || note.title.trim().isEmpty) {
      throw const NotesException('Потрібні ідентифікатор і заголовок.');
    }
    final notes = await load();
    notes.removeWhere((item) => item.id == note.id);
    notes.insert(0, note);
    await _write(notes);
  }

  Future<void> delete(String id) async {
    final notes = await load();
    final count = notes.length;
    notes.removeWhere((item) => item.id == id);
    if (notes.length != count) await _write(notes);
  }

  Future<void> _write(List<Note> notes) async {
    try {
      final file = await _file();
      await file.parent.create(recursive: true);
      // Завершуємо запис у сусідній файл до заміни основного.
      final temporary = File('${file.path}.tmp');
      final data = notes.map((note) => note.toJson()).toList();
      await temporary.writeAsString(jsonEncode(data), flush: true);
      await temporary.rename(file.path);
    } on Exception {
      throw const NotesException('Не вдалося записати файл нотаток.');
    }
  }
}
