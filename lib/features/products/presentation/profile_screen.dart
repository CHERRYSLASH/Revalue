import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/blocs/auth_bloc.dart';
import '../../auth/blocs/auth_event.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person_outline, size: 80),
            const SizedBox(height: AppSpacing.lg),
            const Text('Chereub Rajesh', style: AppText.title),
            const SizedBox(height: AppSpacing.xxxl),
            
            SizedBox(
              width: 200,
              child: OutlinedButton(
                onPressed: () {
                  // Fire the event to delete the JWT and reset the state
                  context.read<AuthBloc>().add(LogoutRequested());
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                ),
                child: const Text('LOG OUT'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
