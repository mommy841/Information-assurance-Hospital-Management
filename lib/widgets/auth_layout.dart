import 'package:flutter/material.dart';

import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';
import 'package:my_first_app/widgets/cafe_logo.dart';

/// Shared na layout ng Log in at Sign up screens.
class AuthLayout extends StatelessWidget {
  final String title, subtitle;
  final List<Widget> children;

  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(26, 24, 26, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: CafeLogo(size: 72)),
                const SizedBox(height: 18),
                Center(child: Text(title, style: heading(30))),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: body(13.5, color: CafeColors.muted),
                  ),
                ),
                const SizedBox(height: 26),
                ...children,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mata icon para i-show/hide ang password.
class EyeToggle extends StatelessWidget {
  final bool hidden;
  final VoidCallback onTap;

  const EyeToggle({super.key, required this.hidden, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(
        hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        size: 20,
        color: CafeColors.muted,
      ),
    );
  }
}
