import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:module_control_2/users/users_repository.dart';
import 'package:module_control_2/users/users_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const usersJson = '''
[{"id":1,"name":"Олена Коваль","email":"olena@example.com",
  "address":{"street":"Садова","suite":"12","city":"Львів"}}]
''';

http.Response reply(String body, [int code = 200]) =>
    http.Response.bytes(utf8.encode(body), code);

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  UsersRepository repository(MockClientHandler handler) {
    final client = MockClient(handler);
    addTearDown(client.close);
    return UsersRepository(client, prefs);
  }

  test('MockClient 200 декодує UTF-8, адресу і зберігає відповідь', () async {
    final repo = repository((request) async {
      expect(request.method, 'GET');
      expect(
        request.url.toString(),
        'https://jsonplaceholder.typicode.com/users',
      );
      return reply(usersJson);
    });
    final result = await repo.load();
    expect(result.fromCache, isFalse);
    expect(result.users.single.name, 'Олена Коваль');
    expect(result.users.single.address.city, 'Львів');
    expect(result.users.single.address.label, 'Львів, Садова, 12');
    expect(prefs.getString(UsersRepository.cacheKey), usersJson);
  });

  test(
    'MockClient 500 повертає контрольовану помилку і зберігає кеш',
    () async {
      await prefs.setString(UsersRepository.cacheKey, usersJson);
      final repo = repository((_) async => reply('Server error', 500));
      await expectLater(
        repo.load(),
        throwsA(
          isA<UsersException>().having((e) => e.statusCode, 'statusCode', 500),
        ),
      );
      expect(prefs.getString(UsersRepository.cacheKey), usersJson);
    },
  );

  test(
    'Коли мережа зникає, відновлюється попередній успішний список',
    () async {
      await repository((_) async => reply(usersJson)).load();
      await prefs.reload();
      final offline = repository(
        (_) async => throw http.ClientException('offline'),
      );
      final result = await offline.load();
      expect(result.fromCache, isTrue);
      expect(result.users.single.address.street, 'Садова');
    },
  );

  test('Порожній список теж є коректною кешованою відповіддю', () async {
    final live = await repository((_) async => reply('[]')).load();
    expect(live.users, isEmpty);
    final offline = repository(
      (_) async => throw const SocketException('offline'),
    );
    final restored = await offline.load();
    expect(restored.fromCache, isTrue);
    expect(restored.users, isEmpty);
  });

  test('Без інтернету та без кешу показується зрозуміла помилка', () async {
    final repo = repository(
      (_) async => throw const SocketException('offline'),
    );
    await expectLater(
      repo.load(),
      throwsA(
        isA<UsersException>().having(
          (e) => e.message,
          'message',
          contains('ще немає'),
        ),
      ),
    );
  });

  test('Некоректний JSON та неповна адреса не замінюють кеш', () async {
    await prefs.setString(UsersRepository.cacheKey, usersJson);
    for (final body in [
      '[',
      '{}',
      '[1]',
      '[{"id":1,"name":"A","email":"x","address":{}}]',
    ]) {
      final repo = repository((_) async => reply(body));
      await expectLater(repo.load(), throwsA(isA<UsersException>()));
      expect(prefs.getString(UsersRepository.cacheKey), usersJson);
    }
  });

  test('Пошкоджений кеш обробляється без необробленого винятку', () async {
    await prefs.setString(UsersRepository.cacheKey, 'broken');
    final repo = repository((_) async => throw http.ClientException('offline'));
    await expectLater(
      repo.load(),
      throwsA(
        isA<UsersException>().having(
          (e) => e.message,
          'message',
          contains('пошкоджено'),
        ),
      ),
    );
  });

  Widget screen(UsersRepository repo) => MaterialApp(
    home: Scaffold(body: UsersScreen(repository: repo)),
  );

  testWidgets('Таймаут рівно через 5 секунд показує офлайн-копію', (
    tester,
  ) async {
    await prefs.setString(UsersRepository.cacheKey, usersJson);
    final pending = Completer<http.Response>();
    final repo = repository((_) => pending.future);
    await tester.pumpWidget(screen(repo));
    await tester.pump(const Duration(milliseconds: 4999));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(find.textContaining('Офлайн'), findsOneWidget);
    expect(find.text('Олена Коваль'), findsOneWidget);
    pending.complete(reply('[]'));
    await tester.pumpAndSettle();
    expect(prefs.getString(UsersRepository.cacheKey), usersJson);
  });

  testWidgets('HTTP 500, повтор, порожній список, оновлення та дані', (
    tester,
  ) async {
    var calls = 0;
    final repo = repository(
      (_) async => switch (++calls) {
        1 => reply('Oops', 500),
        2 => reply('[]'),
        _ => reply(usersJson),
      },
    );
    await tester.pumpWidget(screen(repo));
    await tester.pumpAndSettle();
    expect(find.textContaining('500'), findsOneWidget);
    await tester.tap(find.text('Повторити'));
    await tester.pumpAndSettle();
    expect(find.text('Список порожній'), findsOneWidget);
    await tester.tap(find.byTooltip('Оновити'));
    await tester.pumpAndSettle();
    expect(find.text('Олена Коваль'), findsOneWidget);
    expect(calls, 3);
  });

  testWidgets('Миттєвий HTTP 500 після показу кешу перехоплюється', (
    tester,
  ) async {
    await prefs.setString(UsersRepository.cacheKey, usersJson);
    var attempts = 0;
    final repo = repository((_) async {
      if (++attempts == 1) throw http.ClientException('offline');
      return reply('error', 500);
    });
    await tester.pumpWidget(screen(repo));
    await tester.pumpAndSettle();
    expect(find.textContaining('Офлайн'), findsOneWidget);
    await tester.tap(find.text('Повторити'));
    await tester.pumpAndSettle();
    expect(find.textContaining('HTTP 500'), findsOneWidget);
    expect(find.text('Повторити'), findsOneWidget);
    expect(prefs.getString(UsersRepository.cacheKey), usersJson);
    expect(tester.takeException(), isNull);
  });
}
