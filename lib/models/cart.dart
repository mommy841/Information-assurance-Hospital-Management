import 'package:flutter/foundation.dart';

import 'package:my_first_app/constants/assets.dart';
import 'package:my_first_app/models/menu_item.dart';

class CartLine {
  final String name;
  final String note;
  final int price;
  final String image;
  int qty;

  CartLine(this.name, this.note, this.price, this.image, [this.qty = 1]);
}

class CartModel extends ChangeNotifier {
  final List<CartLine> lines = [];
  final String promoCode = 'COZYBARA';
  bool promoApplied = true;
  final double promoRate = 0.20;
  final int deliveryFee = 50;
  String paymentMethod = 'CASH ON DELIVERY';

  /// May laman na agad ang cart para tumugma sa Figma design.
  /// Burahin ang seed() sa ibaba kung gusto mong walang laman sa simula.
  CartModel() {
    seed();
  }

  void seed() {
    lines.addAll([
      CartLine(
        'Caramel Macchiato',
        'Medium, Oat Milk, Extra Shot, Caramel Syrup',
        500,
        Assets.caramelMacchiato,
      ),
      CartLine(
        'Warm Butter Croissant',
        'Freshly Warmed',
        500,
        Assets.butterCroissant,
      ),
    ]);
  }

  int get subtotal => lines.fold(0, (s, l) => s + l.price * l.qty);
  int get discount => promoApplied ? -(subtotal * promoRate).round() : 0;
  int get delivery => lines.isEmpty ? 0 : deliveryFee;
  int get total => subtotal + discount + delivery;

  void add(MenuItem item) {
    final i = lines.indexWhere((l) => l.name == item.name);
    if (i >= 0) {
      lines[i].qty++;
    } else {
      lines.add(CartLine(item.name, '', item.price, item.image));
    }
    notifyListeners();
  }

  void increase(CartLine l) {
    l.qty++;
    notifyListeners();
  }

  void decrease(CartLine l) {
    l.qty--;
    if (l.qty <= 0) lines.remove(l);
    notifyListeners();
  }

  void togglePromo() {
    promoApplied = !promoApplied;
    notifyListeners();
  }

  void clear() {
    lines.clear();
    notifyListeners();
  }
}
