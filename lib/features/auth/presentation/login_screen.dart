import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import 'signup_screen.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          // Sign-up opens on top of this screen and shows its own errors.
          if (state is AuthError && (ModalRoute.isCurrentOf(context) ?? true)) {
            showAppMessage(context, state.message, status: AppColors.error);
          }
        },
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'REVALUE',
                    textAlign: TextAlign.center,
                    style: AppText.wordmark,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Welcome back.',
                    textAlign: TextAlign.center,
                    style: AppText.bodySecondary,
                  ),
                  const SizedBox(height: AppSpacing.xxxl),

                  // Email Field
                  AppTextField(
                    label: 'Email',
                    hint: 'Enter your email',
                    controller: _emailController,
                    icon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Password Field
                  AppTextField(
                    label: 'Password',
                    hint: 'Enter your password',
                    controller: _passwordController,
                    icon: Icons.lock_outline,
                    isPassword: true,
                  ),
                  const SizedBox(height: AppSpacing.xxl),

                  // Login Button
                  BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, state) {
                      return PrimaryButton(
                        label: 'LOG IN',
                        isLoading: state is AuthLoading,
                        onPressed: () => context.read<AuthBloc>().add(
                          LoginRequested(_emailController.text.trim(), _passwordController.text.trim()),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Switch to Sign Up
                  TextButton(
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (context) => const SignUpScreen()));
                    },
                    child: const Text("Don't have an account? Sign Up", style: TextStyle(color: AppColors.textSecondary)),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
