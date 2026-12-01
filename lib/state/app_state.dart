import 'package:flutter/foundation.dart';

import 'package:my_first_app/models/account.dart';
import 'package:my_first_app/models/cart.dart';
import 'package:my_first_app/models/order.dart';

/// Global state (simple lang para sa school project).
/// Nasa memory lang ang lahat, mawawala kapag nag-restart ang app.
final cart = CartModel();
final history = OrderHistory();
final session = Session();
final accounts = <String, Account>{}; // key = email (lowercase)
final currentTab = ValueNotifier<int>(0);
