import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'user.dart';

class UsersException implements Exception {
  const UsersException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;
  @override
  String toString() => message;
}

class UsersResult {
  const UsersResult(this.users, {this.fromCache = false, this.notice});
  final List<User> users;
  final bool fromCache;
  final String? notice;
}

class UsersRepository {
  UsersRepository(this._client, this._prefs);

  final http.Client _client;
  final SharedPreferences _prefs;
  static final endpoint = Uri.https('jsonplaceholder.typicode.com', '/users');
  static const timeout = Duration(seconds: 5);
  static const cacheKey = 'users.lastSuccess.v1';

  List<User> _parse(String body) {
    final rows = jsonDecode(body);
    if (rows is! List) throw const FormatException();
    return rows
        .map((row) {
          if (row is! Map<String, dynamic>) throw const FormatException();
          return User.fromJson(row);
        })
        .toList(growable: false);
  }

  Future<UsersResult> load() async {
    final http.Response response;
    try {
      response = await _client.get(endpoint).timeout(timeout);
    } on TimeoutException {
      return _offline('Сервер не відповів за 5 секунд.');
    } on http.ClientException {
      return _offline('Немає зв’язку із сервером.');
    } on IOException {
      return _offline('Перевірте підключення до інтернету.');
    }
    if (response.statusCode != 200) {
      throw UsersException(
        'Сервер повернув HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }

    final String body;
    final List<User> users;
    try {
      body = utf8.decode(response.bodyBytes);
      users = _parse(body);
    } on FormatException {
      throw const UsersException('Сервер надіслав некоректні дані.');
    }

    // Зберігаємо лише перевірену відповідь, включно з порожнім списком.
    try {
      if (await _prefs.setString(cacheKey, body)) return UsersResult(users);
    } on Exception {
      // Дані з мережі можна показати й у разі помилки локального запису.
    }
    return UsersResult(users, notice: 'Не вдалося оновити кеш.');
  }

  UsersResult _offline(String reason) {
    try {
      final body = _prefs.getString(cacheKey);
      if (body != null) {
        return UsersResult(_parse(body), fromCache: true, notice: reason);
      }
    } on FormatException {
      throw UsersException('$reason Локальну копію пошкоджено.');
    } on TypeError {
      throw UsersException('$reason Неможливо прочитати кеш.');
    }
    throw UsersException('$reason Збережених даних ще немає.');
  }
}
