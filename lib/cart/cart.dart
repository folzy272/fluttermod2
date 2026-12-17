class Cart {
  final Map<String, int> _items = {};

  void add(String id, [int qty = 1]) {
    if (qty <= 0) throw ArgumentError.value(qty, 'qty');
    _items[id] = (_items[id] ?? 0) + qty;
  }

  void remove(String id) => _items.remove(id);

  int get count => _items.values.fold(0, (a, b) => a + b);
}
