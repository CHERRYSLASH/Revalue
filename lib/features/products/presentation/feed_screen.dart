import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../deals/presentation/deals_screen.dart';
import '../blocs/product_bloc.dart';
import '../blocs/product_state.dart';
import '../data/product_model.dart';
import 'item_card.dart';
import 'item_screen.dart';

/// The newest item of each student.
class FeedScreen extends StatelessWidget {
  const FeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: BlocBuilder<ProductBloc, ProductState>(
        builder: (context, state) {
          if (state is ProductError) return _buildNotice(state.message, AppColors.error);
          if (state is! ProductLoaded) return const Center(child: CircularProgressIndicator());

          final sellers = <int?>{};
          // The server gives the newest first. Sample items have no seller.
          final items = [
            for (final product in state.products)
              if (product.canBeRequested && sellers.add(product.sellerId)) product,
          ];
          if (items.isEmpty) return _buildNotice('Nothing here yet. Be the first to sell something.');

          return ListView.separated(
            padding: EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
            ),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xxxl),
            itemBuilder: (context, index) => _buildPost(context, items[index]),
          );
        },
      ),
    );
  }

  Widget _buildNotice(String text, [Color? color]) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: AppSpacing.sm, right: AppSpacing.md),
          child: DealsButton(),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(text, textAlign: TextAlign.center, style: AppText.body.copyWith(color: color)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPost(BuildContext context, Product product) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: AppSpacing.xl, right: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.sellerName ?? '',
                      style: AppText.heading.copyWith(fontSize: 20, fontWeight: FontWeight.w400),
                    ),
                    if (product.sellerSold > 0)
                      Text(product.sellerRecord, style: AppText.caption.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const DealsButton(),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: GestureDetector(
            onTap: () => ItemScreen.open(context, product),
            // The row below already offers this to screen readers.
            excludeFromSemantics: true,
            child: AspectRatio(
              aspectRatio: 6 / 7,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  Positioned(left: -10, top: -8, right: -10, bottom: -12, child: PhotoGlow(product.imageUrl)),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.large),
                    child: ItemPhoto(product.imageUrl),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // The surrounding Scaffold is behind the photo glow, so the ripple needs its own Material.
        Material(type: MaterialType.transparency, child: ItemRow(product)),
      ],
    );
  }
}
