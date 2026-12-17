import 'package:flutter/material.dart';

import '../ui.dart';
import 'note.dart';
import 'notes_repository.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key, required this.repository});
  final NotesRepository repository;
  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<Note> _notes = [];
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() => _busy = true);
    try {
      final notes = await widget.repository.load();
      if (!mounted) return;
      setState(() {
        _notes = notes;
        _error = null;
      });
    } on NotesException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit([Note? note]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _Editor(repository: widget.repository, note: note),
      ),
    );
    if (mounted && saved == true) await _reload();
  }

  Future<void> _delete(Note note) async {
    final confirmed = await confirmDelete(context, 'Видалити нотатку?');
    if (!mounted || !confirmed) return;
    setState(() => _busy = true);
    try {
      await widget.repository.delete(note.id);
      if (mounted) await _reload();
    } on NotesException catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  String _time(DateTime utc) {
    final t = utc.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.day)}.${two(t.month)}.${t.year}, ${two(t.hour)}:${two(t.minute)}';
  }

  Widget _list() {
    if (_busy) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return InfoView(
        Icons.error_outline,
        'Помилка читання',
        _error!,
        retry: _reload,
      );
    }
    if (_notes.isEmpty) {
      return const InfoView(
        Icons.note_add_outlined,
        'Нотаток ще немає',
        'Натисніть «Додати», щоб створити першу нотатку.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 16),
      itemCount: _notes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final note = _notes[index];
        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _edit(note),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 6, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          note.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        if (note.body.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            note.body,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, height: 1.35),
                          ),
                        ],
                        const SizedBox(height: 12),
                        Text(
                          _time(note.updatedAt),
                          style: const TextStyle(color: muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _delete(note),
                    tooltip: 'Видалити нотатку',
                    icon: const Icon(Icons.delete_outline, color: muted),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      PageTitle(
        'Нотатки',
        action: FilledButton.icon(
          onPressed: _busy || _error != null ? null : () => _edit(),
          icon: const Icon(Icons.add),
          label: const Text('Додати'),
        ),
      ),
      Expanded(child: _list()),
    ],
  );
}

class _Editor extends StatefulWidget {
  const _Editor({required this.repository, this.note});
  final NotesRepository repository;
  final Note? note;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final _title = TextEditingController(text: widget.note?.title);
  late final _body = TextEditingController(text: widget.note?.body);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Введіть заголовок.');
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now().toUtc();
    final note = Note(
      id: widget.note?.id ?? now.microsecondsSinceEpoch.toString(),
      title: _title.text.trim(),
      body: _body.text.trim(),
      updatedAt: now,
    );
    try {
      await widget.repository.save(note);
      if (mounted) Navigator.pop(context, true);
    } on NotesException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Scaffold(
      appBar: AppBar(
        title: Text(widget.note == null ? 'Нова нотатка' : 'Редагування'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                TextField(
                  controller: _title,
                  readOnly: _saving,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Заголовок'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _body,
                  readOnly: _saving,
                  minLines: 5,
                  maxLines: 12,
                  decoration: const InputDecoration(
                    labelText: 'Текст',
                    alignLabelWithHint: true,
                  ),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: const Text('Зберегти'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
