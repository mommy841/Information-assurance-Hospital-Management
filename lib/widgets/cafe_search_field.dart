import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';

class CafeSearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String>? onChanged;

  const CafeSearchField({super.key, required this.hint, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: CafeColors.border, width: 1.4),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: CafeColors.brown, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              onChanged: onChanged,
              style: body(14),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: body(14, color: CafeColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
