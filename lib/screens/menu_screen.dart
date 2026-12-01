import 'package:flutter/material.dart';

import 'package:my_first_app/data/menu_data.dart';
import 'package:my_first_app/models/menu_item.dart';
import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';
import 'package:my_first_app/utils/formatters.dart';
import 'package:my_first_app/widgets/add_button.dart';
import 'package:my_first_app/widgets/cafe_image.dart';
import 'package:my_first_app/widgets/cafe_search_field.dart';
import 'package:my_first_app/widgets/card_decoration.dart';
import 'package:my_first_app/widgets/category_chips.dart';
import 'package:my_first_app/widgets/show_added.dart';

enum MenuSort {
  none('Default'),
  priceLow('Price: Low to High'),
  priceHigh('Price: High to Low');

  final String label;
  const MenuSort(this.label);
}

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  String query = '';
  int selectedCat = 0;
  MenuSort sort = MenuSort.none;

  List<MenuItem> get _visibleItems {
    final q = query.trim().toLowerCase();
    final list = menuItems
        .where(
          (m) =>
              (selectedCat == 0 || m.category == menuCats[selectedCat]) &&
              (q.isEmpty || m.name.toLowerCase().contains(q)),
        )
        .toList();
    switch (sort) {
      case MenuSort.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
      case MenuSort.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
      case MenuSort.none:
        break;
    }
    return list;
  }

  Future<void> _pickSort() async {
    final result = await showModalBottomSheet<MenuSort>(
      context: context,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Sort by', style: heading(18)),
              ),
            ),
            for (final option in MenuSort.values)
              ListTile(
                title: Text(option.label, style: body(14.5)),
                trailing: option == sort
                    ? const Icon(Icons.check, color: CafeColors.brown)
                    : null,
                onTap: () => Navigator.pop(ctx, option),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (result != null) setState(() => sort = result);
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Our Cozy Menu', style: heading(27)),
            Material(
              color: Colors.white,
              shape: CircleBorder(
                side: BorderSide(
                  color: sort == MenuSort.none
                      ? CafeColors.border
                      : CafeColors.brown,
                  width: 1.4,
                ),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: _pickSort,
                child: const SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(Icons.tune, color: CafeColors.dark, size: 18),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        CafeSearchField(
          hint: 'Search for your cozy favorites...',
          onChanged: (v) => setState(() => query = v),
        ),
        const SizedBox(height: 14),
        CategoryChips(
          labels: menuCats,
          selected: selectedCat,
          onSelected: (i) => setState(() => selectedCat = i),
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 50),
            child: Center(
              child: Text(
                'No items found',
                style: body(15, color: CafeColors.muted),
              ),
            ),
          ),
        for (final item in items) _MenuCard(item: item),
      ],
    );
  }
}

class _MenuCard extends StatelessWidget {
  final MenuItem item;

  const _MenuCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(11),
      decoration: cardDecoration(radius: 18),
      child: Row(
        children: [
          CafeImage(item.image, width: 82, height: 82, radius: 14),
          const SizedBox(width: 14),
          Expanded(
            child: SizedBox(
              height: 82,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: body(15, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: body(11.5, color: CafeColors.muted),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        peso(item.price),
                        style: body(
                          16,
                          weight: FontWeight.w800,
                          color: CafeColors.brown,
                        ),
                      ),
                      AddButton(
                        size: 27,
                        onTap: () => showAdded(context, item),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
