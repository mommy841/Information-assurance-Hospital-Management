import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';

class CategoryChips extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  const CategoryChips({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(labels.length, (i) {
          final on = i == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 9),
            child: Material(
              color: on ? CafeColors.brown : CafeColors.chip,
              borderRadius: BorderRadius.circular(30),
              child: InkWell(
                borderRadius: BorderRadius.circular(30),
                onTap: () => onSelected(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 9,
                  ),
                  child: Text(
                    labels[i],
                    style: body(
                      13.5,
                      weight: FontWeight.w700,
                      color: on ? Colors.white : CafeColors.dark,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
