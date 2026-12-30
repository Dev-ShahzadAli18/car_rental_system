import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_input_field.dart';
import '../../widgets/auth_form_page.dart';
import '../../widgets/custom_button.dart';

/// Asks for the emailed 6-digit code. Pops with true once it is accepted.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    this.sendNewCode = false,
  });

  final String email;

  /// True when the user comes from login, so the first code may have expired.
  final bool sendNewCode;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _code = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.sendNewCode) {
      AuthService.resendVerificationCode(widget.email);
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      showAuthMessage(context, 'Enter the 6-digit code');
      return;
    }

    setState(() => _loading = true);
    final error = await AuthService.verifyEmail(
      email: widget.email,
      code: code,
    );
    if (!mounted) return;
    setState(() => _loading = false);

    if (error == null) {
      Navigator.pop(context, true);
    } else {
      showAuthMessage(context, error);
    }
  }

  Future<void> _resend() async {
    final error = await AuthService.resendVerificationCode(widget.email);
    if (!mounted) return;
    showAuthMessage(context, error ?? 'A new code has been sent');
  }

  @override
  Widget build(BuildContext context) {
    return AuthFormPage(
      icon: Icons.mark_email_read_outlined,
      title: 'Verify Your Email',
      subtitle: 'Enter the 6-digit code sent to\n${widget.email}',
      children: [
        AppInputField(
          controller: _code,
          hint: '6-digit code',
          prefixIcon: Icons.pin_outlined,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 20),
        CustomElevatedButton(
          text: 'VERIFY',
          onTap: _loading ? null : _verify,
          loading: _loading,
          backgroundColor: AppColors.primaryDark,
          foregroundColor: Colors.white,
          width: double.infinity,
          height: 54,
          radius: 27,
        ),
        const SizedBox(height: 10),
        ResendCodeButton(onResend: _resend),
      ],
    );
  }
}
