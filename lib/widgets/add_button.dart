import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';

class AddButton extends StatelessWidget {
  final VoidCallback onTap;
  final double size;

  const AddButton({super.key, required this.onTap, this.size = 26});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CafeColors.brown,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(Icons.add, color: Colors.white, size: size * 0.6),
        ),
      ),
    );
  }
}
