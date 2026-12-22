import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/product_bloc.dart';
import '../blocs/product_state.dart';
import '../../cart/blocs/cart_bloc.dart';
import '../../cart/blocs/cart_event.dart';
import '../data/product_model.dart';
import '../../cart/presentation/cart_screen.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Dream Rack'),
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart_outlined, size: AppSizes.iconLg),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const CartScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      ),
      body: Column(
        children: [
          _buildTopToggle(),
          
          const SizedBox(height: AppSpacing.sm),

          Expanded(
            child: BlocBuilder<ProductBloc, ProductState>(
              builder: (context, state) {
                if (state is ProductLoading) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (state is ProductError) {
                  return Center(
                    child: Text(state.message, style: AppText.body.copyWith(color: AppColors.error)),
                  );
                }

                if (state is ProductLoaded) {
                  if (state.products.isEmpty) {
                    return const Center(child: Text("No products found on server.", style: AppText.bodySecondary));
                  }
                  return _buildProductGrid(state.products);
                }

                return const SizedBox.shrink();
              },
            ),
          ),
          
          const SizedBox(height: AppSpacing.navBarClearance),
        ],
      ),
    );
  }

  Widget _buildTopToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.transparent, // Inactive
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Center(
                  child: Text('LOOKS', style: AppText.button.copyWith(color: AppColors.textSecondary)),
                ),
              ),
            ),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.primary, // Active
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Center(
                  child: Text('PRODUCTS', style: AppText.button.copyWith(color: AppColors.onPrimary)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductGrid(List<Product> products) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65, // Taller aspect ratio for clothing images
        crossAxisSpacing: AppSpacing.lg,
        mainAxisSpacing: AppSpacing.xl,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        print("DEBUG: Loading URL -> '${product.imageUrl}'");
        return GestureDetector(
          onTap: () {
            // Adds the item directly to the global cart BLoC!
            context.read<CartBloc>().add(AddProductToCart(product));
            
            showAppMessage(
              context,
              '${product.name} added to cart',
              duration: const Duration(seconds: 1),
            );
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image Container
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  clipBehavior: Clip.antiAlias, // Ensures images respect the rounded corners
                  child: Image.network(
                    product.imageUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(child: CircularProgressIndicator(color: AppColors.faint));
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(child: Icon(Icons.checkroom, color: AppColors.faint, size: 50));
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              
              // Price
              Text(
                '\$${product.price.toStringAsFixed(2)}',
                style: AppText.label,
              ),
              const SizedBox(height: AppSpacing.xs),
              
              Text(
                '@${product.name.replaceAll(' ', '').toLowerCase()}', 
                style: AppText.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }
}
