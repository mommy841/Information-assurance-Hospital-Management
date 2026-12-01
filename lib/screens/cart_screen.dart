import 'package:flutter/material.dart';

import 'package:my_first_app/models/cart.dart';
import 'package:my_first_app/screens/order_confirmed_screen.dart';
import 'package:my_first_app/state/app_state.dart';
import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';
import 'package:my_first_app/utils/formatters.dart';
import 'package:my_first_app/widgets/cafe_image.dart';
import 'package:my_first_app/widgets/card_decoration.dart';
import 'package:my_first_app/widgets/primary_button.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  void _checkout(BuildContext context) {
    // I-save muna sa order history bago i-clear ang cart
    history.place(cart.lines, cart.total);
    cart.clear();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const OrderConfirmedScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) {
        return Column(
          children: [
            Expanded(
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                children: [
                  Text('Your Cozy Cart', style: heading(27)),
                  const SizedBox(height: 16),
                  if (cart.lines.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 60),
                      child: Center(
                        child: Text(
                          'Your cart is empty',
                          style: body(15, color: CafeColors.muted),
                        ),
                      ),
                    ),
                  for (final l in cart.lines) _CartTile(line: l),
                  if (cart.lines.isNotEmpty) ...[
                    _PillRow(
                      label: cart.promoCode,
                      action: cart.promoApplied ? 'Applied' : 'Apply',
                      onTap: cart.togglePromo,
                    ),
                    const SizedBox(height: 12),
                    const _Summary(),
                    const SizedBox(height: 12),
                    _PillRow(
                      label: 'PAYMENT METHOD',
                      action: cart.paymentMethod,
                    ),
                  ],
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: CafeColors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
              child: PrimaryButton(
                label: 'Checkout (${peso(cart.total)})',
                onPressed: cart.lines.isEmpty ? null : () => _checkout(context),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CartTile extends StatelessWidget {
  final CartLine line;

  const _CartTile({required this.line});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(11),
      decoration: cardDecoration(radius: 18),
      child: Row(
        children: [
          CafeImage(line.image, width: 64, height: 64, radius: 12),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.name, style: body(14.5, weight: FontWeight.w800)),
                if (line.note.isNotEmpty)
                  Text(line.note, style: body(10.5, color: CafeColors.muted)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      peso(line.price),
                      style: body(
                        15,
                        weight: FontWeight.w800,
                        color: CafeColors.brown,
                      ),
                    ),
                    _QtyStepper(line: line),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  final CartLine line;

  const _QtyStepper({required this.line});

  Widget _btn(IconData icon, VoidCallback onTap) => InkWell(
    borderRadius: BorderRadius.circular(20),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Icon(icon, size: 14, color: CafeColors.brown),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CafeColors.bg,
      borderRadius: BorderRadius.circular(20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.remove, () => cart.decrease(line)),
          Text('${line.qty}', style: body(13, weight: FontWeight.w800)),
          _btn(Icons.add, () => cart.increase(line)),
        ],
      ),
    );
  }
}

class _PillRow extends StatelessWidget {
  final String label, action;
  final VoidCallback? onTap;

  const _PillRow({required this.label, required this.action, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 5, 5, 5),
      decoration: cardDecoration(radius: 40),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: body(14.5)),
          Material(
            color: CafeColors.green,
            borderRadius: BorderRadius.circular(30),
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: onTap,
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.center,
                child: Text(
                  action,
                  style: body(
                    13.5,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary();

  Widget _row(String l, String r, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(l, style: body(14, color: color ?? CafeColors.muted)),
        Text(
          r,
          style: body(
            14,
            weight: FontWeight.w800,
            color: color ?? CafeColors.dark,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      decoration: cardDecoration(radius: 18),
      child: Column(
        children: [
          _row('Subtotal', peso(cart.subtotal)),
          if (cart.promoApplied)
            _row(
              'Promo Discount (${(cart.promoRate * 100).round()}%)',
              peso(cart.discount),
              color: CafeColors.green,
            ),
          _row('Emissions-Free Delivery', peso(cart.delivery)),
          const Divider(color: CafeColors.border, height: 20, thickness: 1.2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Bill', style: body(16, weight: FontWeight.w800)),
              Text(
                peso(cart.total),
                style: body(
                  19,
                  weight: FontWeight.w800,
                  color: CafeColors.brown,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
