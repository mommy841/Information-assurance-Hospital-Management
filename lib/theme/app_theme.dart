import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData get light => ThemeData(
    scaffoldBackgroundColor: CafeColors.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: CafeColors.brown),
    useMaterial3: true,
  );
}
