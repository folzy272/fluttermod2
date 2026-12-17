import 'package:flutter_test/flutter_test.dart';
import 'package:module_control_2/cart/cart.dart';

void main() {
  late Cart cart;
  setUp(() => cart = Cart());

  test('Початковий кошик порожній', () => expect(cart.count, 0));
  test('Кількість за замовчуванням дорівнює одиниці', () {
    cart.add('A');
    expect(cart.count, 1);
  });
  test('Повторне додавання та різні товари підсумовуються', () {
    cart.add('A', 2);
    cart.add('B', 4);
    cart.add('A', 3);
    expect(cart.count, 9);
  });
  test('Видалення прибирає всі одиниці лише вибраного товару', () {
    cart.add('A', 3);
    cart.add('B', 2);
    cart.remove('A');
    cart.remove('unknown');
    expect(cart.count, 2);
  });
  for (final invalid in [0, -1]) {
    test('Кількість $invalid викликає ArgumentError і не змінює кошик', () {
      cart.add('A', 4);
      expect(() => cart.add('A', invalid), throwsArgumentError);
      expect(cart.count, 4);
    });
  }
}
