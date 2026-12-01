import 'package:flutter/foundation.dart';

import 'package:my_first_app/models/cart.dart';

class Order {
  final int id;
  final DateTime time;
  final List<String> items;
  final int total;

  Order(this.id, this.time, this.items, this.total);
}

class OrderHistory extends ChangeNotifier {
  final List<Order> orders = [];
  int _next = 1001;

  void place(List<CartLine> lines, int total) {
    orders.insert(
      0,
      Order(
        _next++,
        DateTime.now(),
        lines.map((l) => '${l.qty}× ${l.name}').toList(),
        total,
      ),
    );
    notifyListeners();
  }

  /// Burahin lahat ng orders (ginagamit kapag nag-log out).
  void clear() {
    orders.clear();
    _next = 1001;
    notifyListeners();
  }
}
