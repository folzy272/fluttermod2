import 'package:flutter/material.dart';

import '../ui.dart';
import 'search_history_service.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.service});
  final SearchHistoryService service;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _input = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _change(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не вдалося зберегти історію.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _submit(String value) {
    if (value.trim().isEmpty) return;
    _change(() async {
      await widget.service.add(value);
      if (!mounted) return;
      _input.clear();
      FocusScope.of(context).unfocus();
    });
  }

  Future<void> _clear() async {
    final confirmed = await confirmDelete(context, 'Очистити історію пошуку?');
    if (mounted && confirmed) await _change(widget.service.clear);
  }

  @override
  Widget build(BuildContext context) {
    final history = widget.service.getAll();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageTitle('Історія пошуку'),
        TextField(
          key: const Key('searchInput'),
          controller: _input,
          readOnly: _busy,
          textInputAction: TextInputAction.search,
          onSubmitted: _submit,
          decoration: InputDecoration(
            hintText: 'Введіть запит',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: Padding(
              padding: const EdgeInsets.all(5),
              child: IconButton.filled(
                key: const Key('searchButton'),
                tooltip: 'Шукати',
                onPressed: _busy ? null : () => _submit(_input.text),
                icon: const Icon(Icons.arrow_forward, color: Colors.white),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (history.isEmpty)
          const Expanded(
            child: InfoView(
              Icons.history,
              'Історія порожня',
              'Тут з’являться останні десять різних запитів.',
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'Останні запити (${history.length}/10)',
                  style: const TextStyle(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : _clear,
                child: const Text('Очистити'),
              ),
            ],
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.only(bottom: 12),
              itemCount: history.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (context, index) {
                final query = history[index];
                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    leading: const Icon(Icons.history, color: teal),
                    title: Text(
                      query,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: _busy ? null : () => _submit(query),
                    trailing: IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      tooltip: 'Видалити запит',
                      onPressed: _busy
                          ? null
                          : () => _change(() => widget.service.remove(query)),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
