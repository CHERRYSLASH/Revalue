import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/cart_bloc.dart';
import '../blocs/cart_state.dart';
import '../blocs/cart_event.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: AppSizes.iconMd),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Check the look'),
      ),
      body: BlocBuilder<CartBloc, CartState>(
        builder: (context, state) {
          if (state is CartInitial || (state is CartUpdated && state.items.isEmpty)) {
            return const Center(
              child: Text('Your rack is empty.', style: AppText.bodySecondary),
            );
          }

          if (state is CartUpdated) {
            return Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: state.items.length,
                    separatorBuilder: (context, index) => const SizedBox(height: AppSpacing.xl),
                    itemBuilder: (context, index) {
                      final item = state.items[index];
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Dark Image Placeholder (Falls back gracefully if no image)
                          Container(
                            width: 80,
                            height: 90,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceHigh,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: item.product.imageUrl.isNotEmpty
                                ? Image.network(
                                    item.product.imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.image, color: AppColors.faint),
                                  )
                                : const Icon(Icons.image, color: AppColors.faint),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          
                          // Details Column
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.product.name,
                                        style: AppText.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    // Delete Option
                                    GestureDetector(
                                      onTap: () {
                                        context.read<CartBloc>().add(RemoveProductFromCart(item.product));
                                      },
                                      child: const Icon(Icons.close, color: AppColors.textSecondary, size: AppSizes.iconMd),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                
                                // Size and Color Chips
                                Row(
                                  children: [
                                    _buildChip('Size: M'), // Hardcoded for UI aesthetic
                                    const SizedBox(width: AppSpacing.sm),
                                    _buildChip('Color: Black'),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.md),
                                
                                // Price
                                Text(
                                  '\$${item.product.price.toStringAsFixed(2)}',
                                  style: AppText.label,
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                
                // Bottom Checkout Bar
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Total: \$${state.grandTotal.toStringAsFixed(2)}',
                          style: AppText.label.copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PrimaryButton(
                          label: 'PLACE ORDER',
                          onPressed: () {
                            // Simulate Checkout Success
                            showAppMessage(
                              context,
                              'Order placed successfully! 📦',
                              status: AppColors.success,
                            );
                            Navigator.pop(context); // Return to previous screen
                          },
                        ),
                      ],
                    ),
                  ),
                )
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }


  Widget _buildChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.faint),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: AppText.caption,
      ),
    );
  }
}
