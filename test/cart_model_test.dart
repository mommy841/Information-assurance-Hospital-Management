import 'package:flutter_test/flutter_test.dart';

import 'package:my_first_app/constants/assets.dart';
import 'package:my_first_app/data/menu_data.dart';
import 'package:my_first_app/models/cart.dart';
import 'package:my_first_app/models/menu_item.dart';
import 'package:my_first_app/models/order.dart';

void main() {
  group('CartModel', () {
    test('seeded cart computes subtotal, promo discount, delivery, total', () {
      final cart = CartModel();

      expect(cart.subtotal, 1000); // 500 + 500
      expect(cart.discount, -200); // 20% promo
      expect(cart.delivery, 50);
      expect(cart.total, 850);
    });

    test('turning promo off removes the discount', () {
      final cart = CartModel()..togglePromo();

      expect(cart.discount, 0);
      expect(cart.total, 1050);
    });

    test('adding an existing item increases its quantity', () {
      final cart = CartModel();
      const macchiato = MenuItem(
        name: 'Caramel Macchiato',
        description: '',
        price: 500,
        image: Assets.caramelMacchiato,
        category: 'Coffee',
      );

      cart.add(macchiato);

      expect(cart.lines.length, 2);
      expect(cart.lines.first.qty, 2);
      expect(cart.subtotal, 1500);
    });

    test('decreasing quantity to zero removes the line', () {
      final cart = CartModel();
      final line = cart.lines.first;

      cart.decrease(line);

      expect(cart.lines.contains(line), isFalse);
      expect(cart.lines.length, 1);
    });

    test('empty cart has no delivery fee', () {
      final cart = CartModel()..clear();

      expect(cart.lines, isEmpty);
      expect(cart.delivery, 0);
      expect(cart.total, 0);
    });
  });

  group('OrderHistory', () {
    test('place() adds the newest order first', () {
      final history = OrderHistory();
      final cart = CartModel();

      history.place(cart.lines, cart.total);
      history.place(cart.lines, cart.total);

      expect(history.orders.length, 2);
      expect(history.orders.first.id, 1002);
      expect(history.orders.first.items.first, '1× Caramel Macchiato');
    });

    test('clear() empties orders and restarts numbering', () {
      final history = OrderHistory();
      final cart = CartModel();
      history.place(cart.lines, cart.total);

      history.clear();
      history.place(cart.lines, cart.total);

      expect(history.orders.length, 1);
      expect(history.orders.first.id, 1001);
    });
  });

  group('menu data', () {
    test('every popular item exists in the menu', () {
      expect(popularItems, isNotEmpty);
      for (final p in popularItems) {
        expect(menuItems.any((m) => m.name == p.name), isTrue);
      }
    });
  });
}
