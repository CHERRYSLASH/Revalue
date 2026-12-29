import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import 'verify_screen.dart';

/// Asks for a new password, which starts to work once the emailed code is confirmed.
class ResetScreen extends StatefulWidget {
  const ResetScreen({super.key});

  @override
  State<ResetScreen> createState() => _ResetScreenState();
}

class _ResetScreenState extends State<ResetScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  void _sendCode() {
    final email = _email.text.trim();
    final password = _password.text.trim();

    if (email.isEmpty || password.isEmpty) {
      showAppMessage(context, 'Please fill in all fields', status: AppColors.error);
      return;
    }
    if (password != _confirmPassword.text.trim()) {
      showAppMessage(context, 'Passwords do not match', status: AppColors.error);
      return;
    }
    context.read<AuthBloc>().add(ResetRequested(email, password));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Only this screen opens the one for the code.
      canPop: context.watch<AuthBloc>().state is! AuthLoading,
      child: Scaffold(
        appBar: AppBar(),
        body: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) => continueWithCode(context, state, isReset: true),
          builder: (context, state) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Reset your password', style: AppText.display),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'We will email you a code to confirm it is you.',
                  style: AppText.body.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppTextField(
                  label: 'College email',
                  hint: 'Enter your college email',
                  controller: _email,
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'New password',
                  hint: 'At least 8 characters',
                  controller: _password,
                  icon: Icons.lock_outline,
                  isPassword: true,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: 'Confirm new password',
                  hint: 'Repeat your new password',
                  controller: _confirmPassword,
                  icon: Icons.lock_reset_outlined,
                  isPassword: true,
                ),
                const SizedBox(height: AppSpacing.xxl),
                PrimaryButton(label: 'Send code', isLoading: state is AuthLoading, onPressed: _sendCode),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
