import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';

class CafeTextField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final bool error; // true = pula ang border
  final Widget? suffix;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;

  const CafeTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.error = false,
    this.suffix,
    this.keyboardType,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: error ? CafeColors.errorBg : Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: error ? CafeColors.error : CafeColors.border,
          width: error ? 1.8 : 1.4,
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: error ? CafeColors.error : CafeColors.brown,
            size: 21,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscure,
              keyboardType: keyboardType,
              onChanged: onChanged,
              style: body(14),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hint,
                hintStyle: body(
                  14,
                  color: error ? CafeColors.error : CafeColors.muted,
                ),
              ),
            ),
          ),
          ?suffix,
        ],
      ),
    );
  }
}
