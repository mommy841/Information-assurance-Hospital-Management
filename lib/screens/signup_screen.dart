import 'package:flutter/material.dart';

import 'package:my_first_app/models/account.dart';
import 'package:my_first_app/state/app_state.dart';
import 'package:my_first_app/theme/cafe_colors.dart';
import 'package:my_first_app/theme/text_styles.dart';
import 'package:my_first_app/utils/navigation.dart';
import 'package:my_first_app/utils/validators.dart';
import 'package:my_first_app/widgets/auth_layout.dart';
import 'package:my_first_app/widgets/cafe_text_field.dart';
import 'package:my_first_app/widgets/primary_button.dart';
import 'package:my_first_app/widgets/tap_text.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;
  bool _nameErr = false,
      _emailErr = false,
      _passErr = false,
      _confirmErr = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  bool get _anyErr => _nameErr || _emailErr || _passErr || _confirmErr;

  void _submit() {
    final name = _name.text.trim();
    final email = _email.text.trim().toLowerCase();
    final pass = _pass.text;
    final confirm = _confirm.text;

    final nameEmpty = name.isEmpty;
    final emailEmpty = email.isEmpty;
    final passEmpty = pass.isEmpty;
    final confirmEmpty = confirm.isEmpty;
    final emailBad = !emailEmpty && !validEmail(email);
    final passShort = !passEmpty && pass.length < 6;
    final mismatch = !confirmEmpty && confirm != pass;
    final dup = !emailEmpty && !emailBad && accounts.containsKey(email);

    String? err;
    if (nameEmpty || emailEmpty || passEmpty || confirmEmpty) {
      err = 'Please fill in the highlighted fields.';
    } else if (emailBad) {
      err = 'Please enter a valid email.';
    } else if (passShort) {
      err = 'Password must be at least 6 characters.';
    } else if (mismatch) {
      err = 'Passwords do not match.';
    } else if (dup) {
      err = 'That email is already registered.';
    }

    setState(() {
      _nameErr = nameEmpty;
      _emailErr = emailEmpty || emailBad || dup;
      _passErr = passEmpty || passShort;
      _confirmErr = confirmEmpty || mismatch;
      _error = err;
    });
    if (err != null) return;

    final acc = Account(name, email, pass);
    accounts[email] = acc;
    session.login(acc);
    goHome(context);
  }

  // Kapag nag-type ulit sa field, mawawala ang pula ng field na iyon
  void _clear(VoidCallback clearFlag) {
    setState(() {
      clearFlag();
      if (!_anyErr) _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      title: 'Create account',
      subtitle: 'Create your Careline Hospital staff account.',
      children: [
        CafeTextField(
          controller: _name,
          hint: 'Full name',
          icon: Icons.person_outline,
          error: _nameErr,
          onChanged: (_) {
            if (_nameErr) _clear(() => _nameErr = false);
          },
        ),
        const SizedBox(height: 12),
        CafeTextField(
          controller: _email,
          hint: 'Email',
          icon: Icons.mail_outline,
          keyboardType: TextInputType.emailAddress,
          error: _emailErr,
          onChanged: (_) {
            if (_emailErr) _clear(() => _emailErr = false);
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
            if (_passErr) _clear(() => _passErr = false);
          },
        ),
        const SizedBox(height: 12),
        CafeTextField(
          controller: _confirm,
          hint: 'Confirm password',
          icon: Icons.lock_outline,
          obscure: _hide,
          error: _confirmErr,
          onChanged: (_) {
            if (_confirmErr) _clear(() => _confirmErr = false);
          },
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: body(12.5, color: CafeColors.error)),
        ],
        const SizedBox(height: 20),
        PrimaryButton(label: 'Sign up', onPressed: _submit),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Already have an account? ',
              style: body(13.5, color: CafeColors.muted),
            ),
            TapText(
              'Log in',
              style: body(
                13.5,
                weight: FontWeight.w800,
                color: CafeColors.brown,
              ),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ],
    );
  }
}
