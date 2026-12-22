import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import 'feed_screen.dart';
import 'product_screen.dart';
import 'profile_screen.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  /// Switches to the rack. [context] must be inside the shell.
  static void showRack(BuildContext context) =>
      context.findAncestorStateOfType<_MainNavigationShellState>()?._select(_rackIndex);

  static const _rackIndex = 1;

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  static const _sellIndex = 2;

  int _currentIndex = 0;

  // One screen per destination in the bar below. Sell has none yet.
  static const _screens = [
    FeedScreen(),
    ProductScreen(),
    SizedBox.shrink(),
    ProfileScreen(),
    Center(child: Text('Settings are coming soon', style: AppText.body)),
  ];

  static const _destinations = [
    (Icons.layers_outlined, 'Feed'),
    (Icons.checkroom, 'Rack'),
    (Icons.add, 'Sell'),
    (Icons.person_outline, 'Profile'),
    (Icons.tune, 'Settings'),
  ];

  void _select(int index) {
    if (index == _sellIndex) {
      showAppMessage(context, 'Selling is coming soon');
    } else {
      setState(() => _currentIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Screens scroll behind the bar; they add MediaQuery's bottom padding to clear it.
      extendBody: true,
      body: _screens[_currentIndex],
      bottomNavigationBar: _buildBar(),
    );
  }

  Widget _buildBar() {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.background.withValues(alpha: 0), AppColors.background],
          stops: const [0, 0.8],
        ),
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.md),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
          child: Material(
            color: AppColors.surface,
            shape: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(
                children: [
                  for (final (index, (icon, label)) in _destinations.indexed)
                    index == _currentIndex
                        ? _buildDestination(index, icon, label)
                        : Expanded(child: _buildDestination(index, icon, label)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDestination(int index, IconData icon, String label) {
    final selected = index == _currentIndex;

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Ink(
          height: AppSizes.barItem,
          padding: EdgeInsets.symmetric(horizontal: selected ? AppSpacing.lg : 0),
          decoration: ShapeDecoration(
            color: selected ? AppColors.selected : null,
            shape: const StadiumBorder(),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => _select(index),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: selected ? AppColors.textPrimary : AppColors.textSecondary),
                if (selected) ...[
                  const SizedBox(width: AppSpacing.sm),
                  ExcludeSemantics(
                    child: Text(
                      label,
                      style: AppText.label,
                      // The bar has a fixed width, and larger text would push icons out of it.
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
