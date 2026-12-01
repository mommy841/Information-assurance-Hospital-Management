import 'package:my_first_app/constants/assets.dart';
import 'package:my_first_app/models/menu_item.dart';

/// Mga category chips (pareho sa Home at Menu).
const menuCats = ['All', 'Coffee', 'Tea', 'Pastries', 'Cold Drinks', 'Meals'];

/// Ang ilang item ay placeholder lang (ginagamit ulit ang parehong litrato)
/// para may laman ang bawat category. Palitan mo ng sarili mong items.
const menuItems = <MenuItem>[
  MenuItem(
    name: 'Caramel Macchiato',
    description:
        'Rich espresso combined with milk and vanilla, topped with buttery caramel drizzle.',
    price: 500,
    image: Assets.caramelMacchiato,
    category: 'Coffee',
  ),
  MenuItem(
    name: 'Sea Salt Toffee Latte',
    description:
        'Our signature espresso blended with salted toffee syrup, warm milk and whipped cream.',
    price: 500,
    image: Assets.seaSaltLatte,
    category: 'Coffee',
  ),
  MenuItem(
    name: 'Cafe Mocha',
    description: 'Rich espresso blended with dark chocolate and steamed milk.',
    price: 520,
    image: Assets.seaSaltLatte,
    category: 'Coffee',
  ),
  MenuItem(
    name: 'Matcha Green Tea Latte',
    description:
        'Finely ground premium Japanese green tea whisked with creamy steamed milk.',
    price: 500,
    image: Assets.matchaLatte,
    category: 'Tea',
  ),
  MenuItem(
    name: 'Iced Matcha Latte',
    description: 'Ceremonial matcha shaken with cold milk over ice.',
    price: 520,
    image: Assets.matchaLatte,
    category: 'Tea',
  ),
  MenuItem(
    name: 'Warm Butter Croissant',
    description:
        'Flaky, multi-layered French pastry baked fresh with high-quality Normandy butter.',
    price: 500,
    image: Assets.butterCroissant,
    category: 'Pastries',
  ),
  MenuItem(
    name: 'Almond Croissant',
    description:
        'Buttery croissant filled with almond cream and toasted almonds.',
    price: 550,
    image: Assets.butterCroissant,
    category: 'Pastries',
  ),
  MenuItem(
    name: 'Fresh Fruit Juice',
    description: 'Chilled juice made from fresh seasonal fruits.',
    price: 180,
    image: Assets.juice,
    category: 'Cold Drinks',
  ),
  MenuItem(
    name: 'Iced Caramel Latte',
    description: 'Espresso and cold milk over ice with a caramel drizzle.',
    price: 480,
    image: Assets.caramelMacchiato,
    category: 'Cold Drinks',
  ),
  MenuItem(
    name: 'Medium Rare Steak',
    description:
        'Tender sliced steak, seared and cooked medium rare, served with sea salt.',
    price: 3500,
    image: Assets.steak,
    category: 'Meals',
  ),
  MenuItem(
    name: 'Mac & Cheese',
    description:
        'Creamy baked macaroni in a rich cheese sauce, topped with fresh herbs.',
    price: 1600,
    image: Assets.macCheese,
    category: 'Meals',
  ),
  MenuItem(
    name: 'Fried Chicken',
    description: 'Crispy golden fried chicken served hot and fresh.',
    price: 350,
    image: Assets.chicken,
    category: 'Meals',
  ),
];

/// Mga pangalan ng items na lalabas sa "Popular Items" (sa Home), ayon sa order.
/// Kinukuha na lang ang data sa [menuItems] para hindi na i-duplicate.
const _popularNames = [
  'Medium Rare Steak',
  'Mac & Cheese',
  'Matcha Green Tea Latte',
  'Warm Butter Croissant',
  'Fresh Fruit Juice',
  'Caramel Macchiato',
  'Sea Salt Toffee Latte',
  'Fried Chicken',
];

final popularItems = [
  for (final name in _popularNames)
    menuItems.firstWhere((m) => m.name == name),
];
