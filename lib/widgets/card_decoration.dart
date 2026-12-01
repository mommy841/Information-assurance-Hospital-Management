import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';

BoxDecoration cardDecoration({double radius = 18, bool shadow = false}) =>
    BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: CafeColors.border, width: 1.4),
      boxShadow: shadow
          ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ]
          : null,
    );
