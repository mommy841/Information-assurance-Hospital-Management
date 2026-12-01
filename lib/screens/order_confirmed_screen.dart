import 'package:flutter/material.dart';

import 'package:my_first_app/state/app_state.dart';
import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';
import 'package:my_first_app/widgets/cafe_bottom_nav.dart';

enum StepState { done, active, pending }

class OrderConfirmedScreen extends StatelessWidget {
  const OrderConfirmedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final placedAt = TimeOfDay.now().format(context);

    void goToTab(int i) {
      currentTab.value = i;
      Navigator.of(context).popUntil((r) => r.isFirst);
    }

    return Scaffold(
      bottomNavigationBar: CafeBottomNav(currentIndex: 2, onTap: goToTab),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
          children: [
            Center(
              child: CustomPaint(
                size: const Size(167, 146),
                painter: _CheckPainter(),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                'Order Confirmed',
                style: heading(36, color: CafeColors.brown),
              ),
            ),
            Center(
              child: Text(
                'Thanks for your order',
                style: heading(19, color: CafeColors.muted),
              ),
            ),
            const SizedBox(height: 12),
            const _DeliveryCard(),
            const SizedBox(height: 18),
            _TimelineStep(
              title: 'Order Placed',
              subtitle: 'We have received your cozy request.',
              trailing: placedAt,
              state: StepState.done,
            ),
            const _TimelineStep(
              title: 'Preparing Your Brew',
              subtitle:
                  'Our barista is pulling espresso shots & steaming milk.',
              trailing: 'Active',
              state: StepState.active,
            ),
            const _TimelineStep(
              title: 'Out for delivery',
              state: StepState.pending,
            ),
            const _TimelineStep(
              title: 'Order Done',
              subtitle: 'Enjoy your delicious warm treats!',
              state: StepState.pending,
              last: true,
            ),
            const SizedBox(height: 12),
            Center(
              child: SizedBox(
                width: 175,
                height: 38,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CafeColors.green,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(40),
                    ),
                  ),
                  onPressed: () => goToTab(0),
                  child: Text(
                    'Back to Home',
                    style: heading(14, color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Green oval + blocky white check (kamukha ng Figma).
class _CheckPainter extends CustomPainter {
  // Coordinates galing sa design (ellipse box: x 226–553, y 104–391).
  static const _pts = [
    Offset(313, 231),
    Offset(337, 264),
    Offset(484, 177),
    Offset(507, 212),
    Offset(328, 323),
    Offset(275, 257),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawOval(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = CafeColors.green,
    );

    final path = Path();
    for (var i = 0; i < _pts.length; i++) {
      final x = (_pts[i].dx - 226) / 327 * w;
      final y = (_pts[i].dy - 104) / 287 * h;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DeliveryCard extends StatelessWidget {
  const _DeliveryCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      decoration: BoxDecoration(
        color: CafeColors.green,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ESTIMATED DELIVERY',
                  style: body(
                    11.5,
                    weight: FontWeight.w800,
                    color: CafeColors.cream,
                  ),
                ),
                const SizedBox(height: 4),
                Text('~12 mins', style: heading(29, color: Colors.white)),
                const SizedBox(height: 4),
                Text(
                  'Prepped fresh at our downtown outlet',
                  style: body(12, color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: CafeColors.greenSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.coffee_outlined,
              color: Colors.white,
              size: 26,
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final String? subtitle, trailing;
  final StepState state;
  final bool last;

  const _TimelineStep({
    required this.title,
    this.subtitle,
    this.trailing,
    required this.state,
    this.last = false,
  });

  @override
  Widget build(BuildContext context) {
    final done = state == StepState.done;
    final active = state == StepState.active;
    final pending = state == StepState.pending;

    Widget dot() {
      if (done) {
        return Container(
          width: 27,
          height: 27,
          decoration: const BoxDecoration(
            color: CafeColors.green,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, color: Colors.white, size: 16),
        );
      }
      return Container(
        width: 27,
        height: 27,
        decoration: BoxDecoration(
          color: active ? CafeColors.greenTint : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? CafeColors.green : CafeColors.border,
            width: 2.2,
          ),
        ),
        child: Center(
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: active ? CafeColors.green : CafeColors.dotIdle,
              shape: BoxShape.circle,
            ),
          ),
        ),
      );
    }

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: last ? 0 : 66),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: 27,
              child: Column(
                children: [
                  dot(),
                  if (!last)
                    Expanded(
                      child: Container(
                        width: 2.5,
                        color: done ? CafeColors.green : CafeColors.border,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 3, bottom: last ? 0 : 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          title,
                          style: body(
                            15,
                            weight: pending ? FontWeight.w500 : FontWeight.w800,
                            color: pending
                                ? CafeColors.muted
                                : (active ? CafeColors.brown : CafeColors.dark),
                          ),
                        ),
                        if (trailing != null)
                          Text(
                            trailing!,
                            style: body(
                              12,
                              weight: active
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: active
                                  ? CafeColors.brown
                                  : CafeColors.muted,
                            ),
                          ),
                      ],
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: body(12.5, color: CafeColors.muted),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
