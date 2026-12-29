import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';

/// For the screens that ask for a code: opens [VerifyScreen], and closes everything once logged in.
void continueWithCode(BuildContext context, AuthState state, {bool isReset = false}) {
  if (state is AuthAuthenticated) {
    // The first screen, in main.dart, now shows the app. It must stay, as it also handles log out.
    Navigator.of(context).popUntil((route) => route.isFirst);
    if (isReset) showAppMessage(context, 'Password changed', status: AppColors.success);
  }
  // The rest is handled by the code screen while that is open on top.
  if (ModalRoute.isCurrentOf(context) == false) return;
  if (state is AuthCodeSent) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VerifyScreen(email: state.email, token: state.token, isReset: isReset),
      ),
    );
  }
  if (state is AuthError) showAppMessage(context, state.message, status: AppColors.error);
}

/// Asks for the code that was emailed after signing up or resetting the password.
class VerifyScreen extends StatefulWidget {
  final String email;

  /// Tells the server what the code is for.
  final String token;
  final bool isReset;

  const VerifyScreen({super.key, required this.email, required this.token, this.isReset = false});

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  static const _length = 6;
  final _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Tapping a box would otherwise put the invisible cursor somewhere among the digits.
    _code.addListener(() {
      final end = TextSelection.collapsed(offset: _code.text.length);
      if (_code.selection.start != end.start || _code.selection.end != end.end) _code.selection = end;
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _confirm() {
    // The keyboard's Done key also works while the button is off.
    if (context.read<AuthBloc>().state is AuthLoading) return;
    if (_code.text.length < _length) {
      showAppMessage(context, 'Enter all $_length digits', status: AppColors.error);
      return;
    }
    context.read<AuthBloc>().add(CodeSubmitted(widget.token, _code.text));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      // Success is handled by the screen below, with continueWithCode.
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthError) {
            _code.clear();
            showAppMessage(context, state.message, status: AppColors.error);
          }
          if (state is AuthCodeSent) {
            _code.clear();
            showAppMessage(context, 'New code sent', status: AppColors.success);
          }
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Check your email', style: AppText.display),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'We sent a $_length-digit code to',
                  style: AppText.body.copyWith(color: AppColors.textSecondary),
                ),
                Text(widget.email, style: AppText.body),
                const SizedBox(height: AppSpacing.xxl),
                _buildCode(),
                const SizedBox(height: AppSpacing.xxl),
                PrimaryButton(
                  label: widget.isReset ? 'Change password' : 'Confirm',
                  onPressed: _confirm,
                  isLoading: isLoading,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => context.read<AuthBloc>().add(CodeRequested(widget.token, widget.email)),
                  child: const Text('Send a new code'),
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Nothing there after a minute? Look in your spam folder.',
                  style: AppText.label.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// One invisible text field over six boxes, so pasting and autofill work.
  Widget _buildCode() {
    return Stack(
      children: [
        ExcludeSemantics(
          child: ListenableBuilder(
            listenable: _code,
            builder: (context, _) => Row(
              spacing: AppSpacing.sm,
              children: [
                for (var i = 0; i < _length; i++)
                  Expanded(
                    child: Container(
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        border: i == _code.text.length
                            ? Border.all(color: AppColors.primary, width: 2)
                            : null,
                      ),
                      child: Text(
                        i < _code.text.length ? _code.text[i] : '',
                        style: AppText.title.copyWith(fontSize: 26),
                        textScaler: TextScaler.noScaling,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: Semantics(
            label: '$_length-digit code',
            child: TextField(
              controller: _code,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(_length),
              ],
              onSubmitted: (_) => _confirm(),
              showCursor: false,
              expands: true,
              maxLines: null,
              style: const TextStyle(color: Colors.transparent),
              decoration: const InputDecoration(
                filled: false,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
