import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../auth/blocs/auth_bloc.dart';
import '../../auth/blocs/auth_event.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _name = 'Chereub Rajesh';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.all(AppSpacing.xl),
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              children: [
                const Spacer(),
                CircleAvatar(
                  radius: 88,
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.textPrimary,
                  child: Text(
                    _name[0],
                    style: AppText.display.copyWith(fontSize: 72, fontWeight: FontWeight.w300),
                    textScaler: TextScaler.noScaling,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const Text(_name, style: AppText.display, textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.xl),
                const Spacer(flex: 2),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    // Deletes the saved login and returns to the login screen.
                    onPressed: () => context.read<AuthBloc>().add(LogoutRequested()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.error,
                    ),
                    child: const Text('Log out'),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
