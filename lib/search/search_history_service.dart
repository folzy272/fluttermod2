import 'package:shared_preferences/shared_preferences.dart';

class SearchHistoryService {
  SearchHistoryService(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'search.history.v1';
  static const limit = 10;

  List<String> getAll() =>
      List.unmodifiable(_prefs.getStringList(_key) ?? const <String>[]);

  Future<void> add(String query) async {
    final value = query.trim();
    if (value.isEmpty) return;
    final next = [value, ...getAll().where((item) => item != value)];
    await _write(next.take(limit).toList());
  }

  Future<void> remove(String query) async {
    final next = getAll().toList();
    if (next.remove(query.trim())) await _write(next);
  }

  Future<void> clear() async {
    if (!await _prefs.remove(_key)) throw StateError('Помилка очищення');
  }

  Future<void> _write(List<String> values) async {
    if (!await _prefs.setStringList(_key, values)) {
      throw StateError('Помилка запису історії');
    }
  }
}
