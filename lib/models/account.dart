import 'package:flutter/foundation.dart';

class Account {
  String name;
  final String email;
  final String password;
  final bool guest;

  Account(this.name, this.email, this.password) : guest = false;

  Account.guest()
    : name = 'Careline Guest',
      email = '',
      password = '',
      guest = true;
}

class Session extends ChangeNotifier {
  Account? user;

  void login(Account a) {
    user = a;
    notifyListeners();
  }

  void logout() {
    user = null;
    notifyListeners();
  }

  void rename(String name) {
    user?.name = name;
    notifyListeners();
  }
}
