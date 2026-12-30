import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_text_styles.dart';
import '../../widgets/app_input_field.dart';
import '../../widgets/auth_form_page.dart';
import '../../widgets/custom_button.dart';

/// Emails a reset code, then sets a new password. Pops with true when done.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _codeSent = false;
  bool _loading = false;
  bool _hidePassword = true;
  bool _hideConfirm = true;

  Widget _eyeButton(bool hidden, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(
        hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: AppColors.textSecondary,
        size: 20,
      ),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      showAuthMessage(context, 'Please enter your email');
      return;
    }

    setState(() => _loading = true);
    final error = await AuthService.sendPasswordResetCode(email);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (error == null) _codeSent = true;
    });
    showAuthMessage(
      context,
      error ?? 'If an account exists for this email, a code has been sent',
    );
  }

  Future<void> _resetPassword() async {
    // Trimmed because the login form trims passwords too.
    final password = _password.text.trim();
    final code = _code.text.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      showAuthMessage(context, 'Enter the 6-digit code');
      return;
    }
    if (password.isEmpty) {
      showAuthMessage(context, 'Please enter a new password');
      return;
    }
    if (password != _confirmPassword.text.trim()) {
      showAuthMessage(context, 'Passwords do not match');
      return;
    }

    setState(() => _loading = true);
    final error = await AuthService.resetPassword(
      email: _email.text.trim(),
      code: code,
      newPassword: password,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error == null) {
      Navigator.pop(context, true);
    } else {
      showAuthMessage(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormPage(
      icon: Icons.lock_reset_rounded,
      title: _codeSent ? 'Set New Password' : 'Forgot Password?',
      subtitle: _codeSent
          ? 'Enter the 6-digit code sent to\n${_email.text.trim()}'
          : 'Enter your email and we will send you a code',
      children: [
        if (!_codeSent)
          AppInputField(
            controller: _email,
            hint: 'Email Address',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
          )
        else ...[
          AppInputField(
            controller: _code,
            hint: '6-digit code',
            prefixIcon: Icons.pin_outlined,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 14),
          AppInputField(
            controller: _password,
            hint: 'New Password',
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: _hidePassword,
            suffixWidget: _eyeButton(
              _hidePassword,
              () => setState(() => _hidePassword = !_hidePassword),
            ),
          ),
          const SizedBox(height: 14),
          AppInputField(
            controller: _confirmPassword,
            hint: 'Confirm New Password',
            prefixIcon: Icons.lock_outline_rounded,
            obscureText: _hideConfirm,
            suffixWidget: _eyeButton(
              _hideConfirm,
              () => setState(() => _hideConfirm = !_hideConfirm),
            ),
          ),
        ],
        const SizedBox(height: 20),
        CustomElevatedButton(
          text: _codeSent ? 'RESET PASSWORD' : 'SEND CODE',
          onTap: _loading ? null : (_codeSent ? _resetPassword : _sendCode),
          loading: _loading,
          backgroundColor: AppColors.primaryDark,
          foregroundColor: Colors.white,
          width: double.infinity,
          height: 54,
          radius: 27,
        ),
        if (_codeSent) ...[
          const SizedBox(height: 10),
          ResendCodeButton(onResend: _sendCode),
        ],
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Remember your password? ',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Text(
                'Login',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
