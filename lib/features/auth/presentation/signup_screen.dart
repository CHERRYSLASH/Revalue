import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import 'verify_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _onSignUpPressed() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirm = _confirmPasswordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      showAppMessage(context, 'Please fill in all fields', status: AppColors.error);
      return;
    }

    if (password != confirm) {
      showAppMessage(context, 'Passwords do not match', status: AppColors.error);
      return;
    }


    context.read<AuthBloc>().add(SignUpRequested(name, email, password));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthAuthenticated) {
            // The first screen, in main.dart, now shows the app. It must stay, as it also handles log out.
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
          // The rest is handled by the code screen while that is open on top.
          if (ModalRoute.isCurrentOf(context) == false) return;
          if (state is AuthCodeSent) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => VerifyScreen(email: state.email, token: state.token)),
            );
          }
          if (state is AuthError) {
            showAppMessage(context, state.message, status: AppColors.error);
          }
        },
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  MediaQuery.paddingOf(context).top + AppSpacing.xxl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Join Revalue', style: AppText.display),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Create an account to start building your dream rack.',
                      style: AppText.body.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    AppTextField(
                      label: 'Full name',
                      hint: 'Enter your name',
                      controller: _nameController,
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: 'College email',
                      hint: 'Enter your college email',
                      controller: _emailController,
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: 'Password',
                      hint: 'Create a password',
                      controller: _passwordController,
                      icon: Icons.lock_outline,
                      isPassword: true,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: 'Confirm password',
                      hint: 'Repeat your password',
                      controller: _confirmPasswordController,
                      icon: Icons.lock_reset_outlined,
                      isPassword: true,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        return PrimaryButton(
                          label: 'Create account',
                          isLoading: state is AuthLoading,
                          onPressed: _onSignUpPressed,
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Already have an account? Log in'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
