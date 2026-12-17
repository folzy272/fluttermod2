class Note {
  const Note({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String body;
  final DateTime updatedAt;

  factory Note.fromJson(Map<String, dynamic> json) {
    if (json case {
      'id': String id,
      'title': String title,
      'body': String body,
      'updatedAt': String timestamp,
    }) {
      final time = DateTime.tryParse(timestamp);
      if (id.trim().isNotEmpty && title.trim().isNotEmpty && time != null) {
        return Note(id: id, title: title, body: body, updatedAt: time.toUtc());
      }
    }
    throw const FormatException('Некоректні поля нотатки');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };
}
