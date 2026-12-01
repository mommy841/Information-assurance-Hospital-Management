import 'package:flutter/material.dart';

import 'package:my_first_app/models/account.dart';
import 'package:my_first_app/screens/signup_screen.dart';
import 'package:my_first_app/state/app_state.dart';
import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';
import 'package:my_first_app/utils/navigation.dart';
import 'package:my_first_app/widgets/auth_layout.dart';
import 'package:my_first_app/widgets/cafe_text_field.dart';
import 'package:my_first_app/widgets/primary_button.dart';
import 'package:my_first_app/widgets/tap_text.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;
  bool _emailErr = false, _passErr = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _submit() {
    final email = _email.text.trim().toLowerCase();
    final pass = _pass.text;

    // Walang laman -> pula ang field na iyon
    if (email.isEmpty || pass.isEmpty) {
      setState(() {
        _emailErr = email.isEmpty;
        _passErr = pass.isEmpty;
        _error = 'Please fill in the highlighted fields.';
      });
      return;
    }

    final acc = accounts[email];
    if (acc == null || acc.password != pass) {
      setState(() {
        _emailErr = true;
        _passErr = true;
        _error = 'Incorrect email or password.';
      });
      return;
    }
    session.login(acc);
    goHome(context);
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Welcome back',
      subtitle: 'Log in to your cozy corner.',
      children: [
        CafeTextField(
          controller: _email,
          hint: 'Email',
          icon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          error: _emailErr,
          onChanged: (_) {
            if (_emailErr) {
              setState(() {
                _emailErr = false;
                if (!_passErr) _error = null;
              });
            }
          },
        ),
        const SizedBox(height: 12),
        CafeTextField(
          controller: _pass,
          hint: 'Password',
          icon: Icons.lock_outline,
          obscure: _hide,
          error: _passErr,
          suffix: EyeToggle(
            hidden: _hide,
            onTap: () => setState(() => _hide = !_hide),
          ),
          onChanged: (_) {
            if (_passErr) {
              setState(() {
                _passErr = false;
                if (!_emailErr) _error = null;
              });
            }
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: body(12.5, color: CafeColors.error)),
        ],
        const SizedBox(height: 20),
        PrimaryButton(label: 'Log in', onPressed: _submit),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('New here? ', style: body(13.5, color: CafeColors.muted)),
            TapText(
              'Sign up',
              style: body(
                13.5,
                weight: FontWeight.w800,
                color: CafeColors.brown,
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SignUpScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Center(
          child: TapText(
            'Continue as guest',
            style: body(
              13.5,
              weight: FontWeight.w700,
              color: CafeColors.muted,
            ),
            onTap: () {
              session.login(Account.guest());
              goHome(context);
            },
          ),
        ),
      ],
    );
  }
}
