import 'package:flutter/material.dart';

/// Text na mapipindot (may ripple effect at mas malaking tap area).
class TapText extends StatelessWidget {
  final String label;
  final TextStyle style;
  final VoidCallback onTap;

  const TapText(this.label, {super.key, required this.style, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Text(label, style: style),
      ),
    );
  }
}
