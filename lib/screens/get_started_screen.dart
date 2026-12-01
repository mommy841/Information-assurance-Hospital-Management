import 'package:flutter/material.dart';

import 'package:my_first_app/constants/assets.dart';
import 'package:my_first_app/screens/login_screen.dart';
import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';
import 'package:my_first_app/widgets/cafe_logo.dart';
import 'package:my_first_app/widgets/primary_button.dart';

/// Color matrix na ginamit para tumugma ang splash background sa Figma.
const _splashColorFilter = ColorFilter.matrix(<double>[
  1.013, 0, 0, 0, -85.6, //
  0, 1.016, 0, 0, -102.9, //
  0, 0, 1.02, 0, -113, //
  0, 0, 0, 1, 0, //
]);

class GetStartedScreen extends StatelessWidget {
  const GetStartedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth, h = c.maxHeight;
          return Stack(
            fit: StackFit.expand,
            children: [
              const _SplashBackground(),
              // Logo
              Positioned(
                top: h * 0.226 - 43,
                left: 0,
                right: 0,
                child: const Center(child: CafeLogo(size: 86)),
              ),
              // Title + tagline
              Positioned(
                top: h * 0.335,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    Text(
                      'Careline Hospital',
                      style: heading(38, color: CafeColors.cream),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'HOSPITAL MANAGEMENT SYSTEM',
                      style: body(
                        11.5,
                        color: CafeColors.cream.withValues(alpha: 0.8),
                        weight: FontWeight.w400,
                      ).copyWith(letterSpacing: 0.3),
                    ),
                  ],
                ),
              ),
              // Button
              Positioned(
                top: h * 0.72 - 23,
                left: w * 0.19,
                right: w * 0.19,
                child: PrimaryButton(
                  label: 'Get Started',
                  height: 46,
                  fontSize: 16,
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: _splashColorFilter,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: CafeColors.bg),
          Image.asset(
            Assets.splashBg,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF7A5A43),
                    Color(0xFF8B6A50),
                    Color(0xFF6F4E37),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
