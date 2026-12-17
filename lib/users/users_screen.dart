import 'package:flutter/material.dart';

import '../ui.dart';
import 'users_repository.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key, required this.repository});
  final UsersRepository repository;
  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  bool _loading = false;
  String? _error;
  UsersResult? _data;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await widget.repository.load();
      if (mounted) setState(() => _data = data);
    } on UsersException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on Exception {
      if (mounted) setState(() => _error = 'Спробуйте ще раз.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _content() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return InfoView(
        Icons.cloud_off_outlined,
        'Не вдалося завантажити',
        _error!,
        retry: _refresh,
      );
    }
    final result = _data!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (result.notice != null)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xffffedca),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (result.fromCache)
                  const Text(
                    'Офлайн. Дані з кешу',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                Text(result.notice!),
                TextButton(onPressed: _refresh, child: const Text('Повторити')),
              ],
            ),
          ),
        if (result.users.isEmpty)
          const Expanded(
            child: InfoView(
              Icons.people_outline,
              'Список порожній',
              'У відповіді немає користувачів.',
            ),
          )
        else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.only(bottom: 16),
              itemCount: result.users.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final user = result.users[index];
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        backgroundColor: mist,
                        foregroundColor: teal,
                        child: Text(user.name.characters.first.toUpperCase()),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                            Text(
                              user.email,
                              style: const TextStyle(color: teal),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              user.address.label,
                              style: const TextStyle(color: muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      PageTitle(
        'Користувачі',
        action: IconButton.filledTonal(
          tooltip: 'Оновити',
          icon: const Icon(Icons.refresh),
          onPressed: _loading ? null : _refresh,
        ),
      ),
      Expanded(child: _content()),
    ],
  );
}
