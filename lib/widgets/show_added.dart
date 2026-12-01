import 'package:flutter/material.dart';

import 'package:my_first_app/models/menu_item.dart';
import 'package:my_first_app/state/app_state.dart';

/// Idagdag ang item sa cart at magpakita ng maikling snackbar.
void showAdded(BuildContext context, MenuItem item) {
  cart.add(item);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('${item.name} added to cart'),
        duration: const Duration(seconds: 1),
      ),
    );
}
