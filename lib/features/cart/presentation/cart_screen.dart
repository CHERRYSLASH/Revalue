import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../../theme/photo_tint.dart';
import '../../products/presentation/navbar.dart';
import '../blocs/cart_bloc.dart';
import '../blocs/cart_event.dart';
import '../blocs/cart_state.dart';
import '../data/cart_item_model.dart';

/// Opens the cart.
class CartButton extends StatelessWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.shopping_bag_outlined),
      tooltip: 'Cart',
      onPressed: () async {
        final goToRack = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (context) => const CartScreen()),
        );
        if (goToRack == true && context.mounted) MainNavigationShell.showRack(context);
      },
    );
  }
}

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your cart'), titleSpacing: 0),
      body: BlocBuilder<CartBloc, CartState>(
        builder: (context, state) {
          if (state is! CartUpdated || state.items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.checkroom, size: 112, color: AppColors.textSecondary),
                    const SizedBox(height: AppSpacing.sm),
                    const Text('Your cart is empty', style: AppText.title, textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Tap an item on your rack to add it.',
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    PrimaryButton(label: 'Go to my rack', onPressed: () => Navigator.pop(context, true)),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.lg),
                  itemCount: state.items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _buildItem(context, state.items[index]),
                ),
              ),
              _buildSummary(context, state),
            ],
          );
        },
      ),
    );
  }

  Widget _buildItem(BuildContext context, CartItem item) {
    final product = item.product;
    final seller = product.sellerName;
    final secondary = AppText.caption.copyWith(color: AppColors.textSecondary);

    return PhotoTint(
      url: product.imageUrl,
      builder: (context, tint) => ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          color: tint,
          constraints: const BoxConstraints(minHeight: 136),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 122,
                child: FadeOut(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  child: ItemPhoto(product.imageUrl),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(130, AppSpacing.lg, AppSpacing.sm, AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      item.quantity > 1 ? '${product.name} x${item.quantity}' : product.name,
                      style: AppText.label.copyWith(fontSize: 15),
                    ),
                    if (product.details.isNotEmpty) Text(product.details, style: secondary),
                    if (seller != null) Text('From $seller', style: secondary),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ItemPrice(price: product.price, originalPrice: product.originalPrice),
                        TextButton(
                          onPressed: () => context.read<CartBloc>().add(RemoveProductFromCart(product)),
                          child: Text('Remove', semanticsLabel: 'Remove ${product.name}'),
                        ),
                      ],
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

  Widget _buildSummary(BuildContext context, CartUpdated state) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text('Total', style: AppText.heading.copyWith(fontWeight: FontWeight.w400))),
                  Text(formatPrice(state.grandTotal), style: AppText.display),
                ],
              ),
              if (state.savings > 0)
                Text(
                  'You save ${formatPrice(state.savings)} compared with buying new',
                  style: AppText.label.copyWith(color: AppColors.success, fontWeight: FontWeight.w400),
                ),
              const SizedBox(height: AppSpacing.lg),
              PrimaryButton(
                label: 'Place order',
                onPressed: () {
                  // Simulate Checkout Success
                  context.read<CartBloc>().add(ClearCart());
                  showAppMessage(context, 'Order placed', status: AppColors.success);
                  Navigator.pop(context); // Return to previous screen
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
