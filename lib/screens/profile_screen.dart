import 'package:flutter/material.dart';

import 'package:my_first_app/models/order.dart';
import 'package:my_first_app/state/app_state.dart';
import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';
import 'package:my_first_app/utils/formatters.dart';
import 'package:my_first_app/utils/navigation.dart';
import 'package:my_first_app/widgets/card_decoration.dart';
import 'package:my_first_app/widgets/primary_button.dart';
import 'package:my_first_app/widgets/tap_text.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _editName(BuildContext context) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initial: session.user?.name ?? ''),
    );
    if (result != null && result.isNotEmpty) session.rename(result);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([session, history]),
      builder: (context, _) {
        final user = session.user;
        final guest = user == null || user.guest;
        return ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
          children: [
            Center(child: Text('Profile', style: heading(24))),
            const SizedBox(height: 28),
            Center(
              child: Container(
                width: 96,
                height: 96,
                decoration: const BoxDecoration(
                  color: CafeColors.chip,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person,
                  size: 52,
                  color: CafeColors.brown,
                ),
              ),
            ),
            const SizedBox(height: 14),
              Center(
              child: Text(user?.name ?? 'Careline Guest', style: heading(20)),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                guest ? 'Browsing as guest' : user.email,
                style: body(13, color: CafeColors.muted),
              ),
            ),
            if (!guest) ...[
              const SizedBox(height: 8),
              Center(
                child: TapText(
                  'Edit name',
                  style: body(
                    13,
                    weight: FontWeight.w800,
                    color: CafeColors.brown,
                  ),
                  onTap: () => _editName(context),
                ),
              ),
            ],
            const SizedBox(height: 26),
            Text('Order History', style: heading(18)),
            const SizedBox(height: 12),
            if (history.orders.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: cardDecoration(radius: 18),
                child: Center(
                  child: Text(
                    'No orders yet',
                    style: body(14, color: CafeColors.muted),
                  ),
                ),
              ),
            for (final o in history.orders) _OrderCard(order: o),
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'Log out',
              onPressed: () => logOut(context),
            ),
          ],
        );
      },
    );
  }
}

/// Dialog na may sariling TextEditingController (na-di-dispose nang maayos).
class _EditNameDialog extends StatefulWidget {
  final String initial;

  const _EditNameDialog({required this.initial});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit name', style: heading(18)),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Your name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: cardDecoration(radius: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order #${order.id}',
                  style: body(14.5, weight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  order.items.join(', '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: body(12, color: CafeColors.muted),
                ),
                const SizedBox(height: 6),
                Text(
                  formatTime(order.time),
                  style: body(11.5, color: CafeColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            peso(order.total),
            style: body(15, weight: FontWeight.w800, color: CafeColors.brown),
          ),
        ],
      ),
    );
  }
}
