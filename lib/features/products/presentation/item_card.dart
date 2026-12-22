import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../../theme/photo_tint.dart';
import '../data/product_model.dart';
import 'item_screen.dart';

/// An item for sale on a card tinted by its photo. Tapping it opens the item's page.
class ItemCard extends StatelessWidget {
  final Product product;

  /// Large cards fill the width and also show the seller and the original price.
  final bool large;

  /// A few words after the price, such as "Reserved".
  final String? note;

  const ItemCard(this.product, {super.key, this.large = false, this.note});

  @override
  Widget build(BuildContext context) {
    final secondary = AppText.caption.copyWith(color: AppColors.textSecondary);
    final radius = BorderRadius.circular(large ? AppRadius.large : AppRadius.card);
    final seller = product.sellerName;

    final Widget text = large
        ? Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(product.name, style: AppText.heading),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.md,
                  children: [
                    Text(
                      [
                        if (product.details.isNotEmpty) product.details,
                        if (seller != null) 'from $seller',
                      ].join(', '),
                      style: secondary,
                    ),
                    ItemPrice(price: product.price, originalPrice: product.originalPrice),
                    if (note != null) Text(note!, style: secondary),
                  ],
                ),
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(product.name, style: AppText.label.copyWith(fontSize: 13)),
                if (product.details.isNotEmpty) Text(product.details, style: secondary),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(formatPrice(product.price), style: AppText.heading.copyWith(fontSize: 16)),
                    if (note != null) Text(note!, style: secondary),
                  ],
                ),
              ],
            ),
          );

    return PhotoTint(
      url: product.imageUrl,
      builder: (context, tint) => MergeSemantics(
        child: Semantics(
          button: true,
          child: ClipRRect(
            borderRadius: radius,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              color: tint,
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: large ? 262 : 132,
                        child: FadeOut(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          child: ItemPhoto(product.imageUrl),
                        ),
                      ),
                      text,
                    ],
                  ),
                  // On top, so the ripple also shows over the photo.
                  Positioned.fill(
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(onTap: () => ItemScreen.open(context, product)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small cards side by side, all as tall as the tallest one.
class ItemCardRow extends StatelessWidget {
  final List<Product> products;

  /// How many cards fit. Missing ones leave a gap.
  final int columns;
  final String? Function(Product product)? noteFor;

  const ItemCardRow(this.products, {super.key, required this.columns, this.noteFor});

  /// Small cards are too narrow for large text or a very small phone. Use large ones there.
  static bool fits(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) <= 1.2 && MediaQuery.sizeOf(context).width >= 340;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          for (var i = 0; i < columns; i++)
            Expanded(child: i < products.length
                  ? ItemCard(products[i], note: noteFor?.call(products[i]))
                  : const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// An item as a plain row, for the list under an outfit. Tapping it opens the item's page.
class ItemRow extends StatelessWidget {
  final Product product;

  const ItemRow(this.product, {super.key});

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => ItemScreen.open(context, product),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: 6),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.thumbnail),
                  child: SizedBox(width: 48, height: 56, child: ItemPhoto(product.imageUrl)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: AppText.label.copyWith(fontWeight: FontWeight.w400)),
                      if (product.details.isNotEmpty)
                        Text(
                          product.details,
                          style: AppText.caption.copyWith(color: AppColors.textSecondary),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Text(formatPrice(product.price), style: AppText.heading.copyWith(fontSize: 17)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
