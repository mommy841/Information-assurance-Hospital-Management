import 'package:flutter/material.dart';

import 'package:my_first_app/data/menu_data.dart';
import 'package:my_first_app/models/menu_item.dart';
import 'package:my_first_app/state/app_state.dart';
import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';
import 'package:my_first_app/utils/formatters.dart';
import 'package:my_first_app/widgets/add_button.dart';
import 'package:my_first_app/widgets/cafe_image.dart';
import 'package:my_first_app/widgets/cafe_search_field.dart';
import 'package:my_first_app/widgets/card_decoration.dart';
import 'package:my_first_app/widgets/category_chips.dart';
import 'package:my_first_app/widgets/show_added.dart';
import 'package:my_first_app/widgets/tap_text.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedCat = 0;
  String query = '';

  @override
  Widget build(BuildContext context) {
    // Ang chips at search sa Home ay nagfi-filter ng Popular Items dito.
    final q = query.trim().toLowerCase();
    final shown = popularItems
        .where(
          (m) =>
              (selectedCat == 0 || m.category == menuCats[selectedCat]) &&
              (q.isEmpty || m.name.toLowerCase().contains(q)),
        )
        .toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
      children: [
        Center(child: Text('HOME', style: heading(24))),
        const SizedBox(height: 26),
        CafeSearchField(
          hint: 'Search',
          onChanged: (v) => setState(() => query = v),
        ),
        const SizedBox(height: 16),
        Text('Categories', style: heading(18)),
        const SizedBox(height: 12),
        CategoryChips(
          labels: menuCats,
          selected: selectedCat,
          onSelected: (i) => setState(() => selectedCat = i),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Popular Items', style: heading(18)),
            TapText(
              'See All',
              style: body(14, weight: FontWeight.w800, color: CafeColors.brown),
              onTap: () => currentTab.value = 1, // punta sa Menu
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 50),
            child: Center(
              child: Text(
                'No items found',
                style: body(15, color: CafeColors.muted),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: shown.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 20,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (_, i) => _PopularCard(item: shown[i]),
          ),
        ),
      ],
    );
  }
}

class _PopularCard extends StatelessWidget {
  final MenuItem item;

  const _PopularCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 9, 9, 10),
      decoration: cardDecoration(radius: 16, shadow: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SizedBox(
              width: double.infinity,
              child: CafeImage(item.image, radius: 14),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: body(13, weight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                peso(item.price),
                style: body(
                  14,
                  weight: FontWeight.w800,
                  color: CafeColors.brown,
                ),
              ),
              AddButton(size: 26, onTap: () => showAdded(context, item)),
            ],
          ),
        ],
      ),
    );
  }
}
