import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';

class CafeBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CafeBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  // (icon kapag hindi napili, icon kapag napili, label)
  static const _items = [
    (Icons.home_outlined, Icons.home, 'Home'),
    (Icons.coffee_outlined, Icons.coffee, 'Menu'),
    (Icons.shopping_bag_outlined, Icons.shopping_bag, 'Cart'),
    (Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: CafeColors.border)),
      ),
      child: Material(
        color: Colors.white,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_items.length, (i) {
                final on = i == currentIndex;
                final item = _items[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onTap(i),
                  child: SizedBox(
                    width: 74,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            on ? item.$2 : item.$1,
                            size: 26,
                            color: on ? CafeColors.brown : CafeColors.muted,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item.$3,
                            style: body(
                              11.5,
                              weight: on ? FontWeight.w800 : FontWeight.w500,
                              color: on ? CafeColors.dark : CafeColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
