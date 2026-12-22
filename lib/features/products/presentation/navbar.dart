import 'package:flutter/material.dart';
import 'feed_screen.dart';
import 'product_screen.dart';
import 'profile_screen.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const FeedScreen(),         
    const ProductScreen(),    
    const ProfileScreen(),     
    const Center(child: Text('Settings Page', style: AppText.body)),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true, 
      body: _screens[_currentIndex],
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 64,
          margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildNavIcon(Icons.layers_outlined, 0),        // Feed
              _buildNavIcon(Icons.inventory_2_outlined, 1),   // Products
              _buildCenterActionButton(),                     // Center (no screen)
              _buildNavIcon(Icons.person_outline, 2), 
              _buildNavIcon(Icons.settings_outlined, 3),        // Profile (Index 2)
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavIcon(IconData icon, int index) {
    final bool isSelected = _currentIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _currentIndex = index),
      child: Icon(
        icon,
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
        size: AppSizes.iconLg,
      ),
    );
  }

  Widget _buildCenterActionButton() {
    return GestureDetector(
      onTap: () {
      },
      child: Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.add, color: AppColors.onPrimary, size: AppSizes.iconLg),
      ),
    );
  }
}
