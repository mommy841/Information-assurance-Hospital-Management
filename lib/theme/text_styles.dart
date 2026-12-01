import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';

TextStyle heading(double size, {Color color = CafeColors.dark}) => TextStyle(
  fontFamily: 'serif',
  fontSize: size,
  fontWeight: FontWeight.w700,
  color: color,
);

TextStyle body(
  double size, {
  Color color = CafeColors.dark,
  FontWeight weight = FontWeight.w500,
}) => TextStyle(fontSize: size, fontWeight: weight, color: color);
