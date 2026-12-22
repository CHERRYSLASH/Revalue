import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import 'reset_screen.dart';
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
          // Sign-up and reset open on top of this screen and show their own errors.
          if (state is AuthError && (ModalRoute.isCurrentOf(context) ?? true)) {
            showAppMessage(context, state.message, status: AppColors.error);
          }
        },
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _PhotoFan(),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Revalue', style: AppText.display, textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.xl),
                    AppTextField(
                      label: 'Email',
                      hint: 'Enter your email',
                      controller: _emailController,
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppTextField(
                      label: 'Password',
                      hint: 'Enter your password',
                      controller: _passwordController,
                      icon: Icons.lock_outline,
                      isPassword: true,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const ResetScreen()));
                        },
                        style: TextButton.styleFrom(padding: const EdgeInsets.only(left: AppSpacing.lg)),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    BlocBuilder<AuthBloc, AuthState>(
                      builder: (context, state) {
                        return PrimaryButton(
                          label: 'Log in',
                          isLoading: state is AuthLoading,
                          onPressed: () => context.read<AuthBloc>().add(
                            LoginRequested(_emailController.text.trim(), _passwordController.text.trim()),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      onPressed: () {
                        Navigator.push(context, MaterialPageRoute(builder: (context) => const SignUpScreen()));
                      },
                      child: const Text("Don't have an account? Sign up"),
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

/// Three overlapping photos behind the status bar. Bundled, so they show without a connection.
class _PhotoFan extends StatelessWidget {
  const _PhotoFan();

  @override
  Widget build(BuildContext context) {
    Widget photo(String name, double width, double height) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            image: DecorationImage(image: AssetImage('assets/images/login_$name.jpg'), fit: BoxFit.cover),
          ),
        );

    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + AppSpacing.lg),
      child: SizedBox(
        height: 256,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Transform.translate(
              offset: const Offset(-154, 10),
              child: Transform.rotate(angle: -0.16, child: photo('shirt', 150, 206)),
            ),
            Transform.translate(
              offset: const Offset(154, 10),
              child: Transform.rotate(angle: 0.16, child: photo('tee', 150, 206)),
            ),
            photo('jacket', 182, 256),
          ],
        ),
      ),
    );
  }
}
