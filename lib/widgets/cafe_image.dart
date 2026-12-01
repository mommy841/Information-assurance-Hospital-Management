import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';

/// Image na hindi mag-c-crash kung wala pa yung file.
class CafeImage extends StatelessWidget {
  final String path;
  final double? width, height;
  final double radius;

  const CafeImage(
    this.path, {
    super.key,
    this.width,
    this.height,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        path,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: height,
          color: CafeColors.chip,
          child: const Icon(Icons.coffee, color: CafeColors.brown),
        ),
      ),
    );
  }
}
