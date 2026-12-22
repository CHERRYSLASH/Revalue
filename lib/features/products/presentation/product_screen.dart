import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../cart/presentation/cart_screen.dart';
import '../blocs/product_bloc.dart';
import '../blocs/product_state.dart';
import '../data/product_model.dart';
import 'item_card.dart';

class ProductScreen extends StatelessWidget {
  const ProductScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        // Shrinks instead of being cut off when the phone uses large text.
        title: const FittedBox(fit: BoxFit.scaleDown, child: Text('My Dream Rack')),
        titleSpacing: AppSpacing.xl,
        actionsPadding: const EdgeInsets.only(right: AppSpacing.md),
        actions: const [CartButton()],
      ),
      body: Column(
        children: [
          _buildTopToggle(),
          Expanded(
            child: BlocBuilder<ProductBloc, ProductState>(
              builder: (context, state) {
                if (state is ProductLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is ProductError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Text(state.message, style: AppText.body.copyWith(color: AppColors.error)),
                    ),
                  );
                }

                if (state is ProductLoaded) {
                  if (state.products.isEmpty) {
                    return const Center(child: Text('Nothing on the rack yet', style: AppText.body));
                  }
                  return _buildRack(context, state.products);
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopToggle() {
    Widget side(String label, {required bool selected}) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: selected ? AppColors.selected : null,
              shape: const StadiumBorder(),
            ),
            child: Text(
              label,
              style: AppText.label.copyWith(color: selected ? null : AppColors.textSecondary),
            ),
          ),
        );

    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.md),
      padding: const EdgeInsets.all(5),
      decoration: const ShapeDecoration(color: AppColors.surface, shape: StadiumBorder()),
      child: Row(children: [side('Looks', selected: false), side('Products', selected: true)]),
    );
  }

  /// One large card, then a row of three small ones, repeated.
  Widget _buildRack(BuildContext context, List<Product> products) {
    // Three cards side by side are too narrow for large text or a very small phone.
    final onlyLarge =
        MediaQuery.textScalerOf(context).scale(1) > 1.2 || MediaQuery.sizeOf(context).width < 340;

    final rows = <Widget>[
      if (onlyLarge)
        for (final product in products) ItemCard(product, large: true)
      else
        for (var i = 0; i < products.length; i += 4) ...[
          ItemCard(products[i], large: true),
          if (i + 1 < products.length) _buildSmallRow(products.skip(i + 1).take(3).toList()),
        ],
    ];

    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        MediaQuery.paddingOf(context).bottom + AppSpacing.lg,
      ),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, index) => rows[index],
    );
  }

  Widget _buildSmallRow(List<Product> products) {
    // Makes the three cards as tall as the tallest one.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(child: i < products.length ? ItemCard(products[i]) : const SizedBox.shrink()),
          ],
        ],
      ),
    );
  }
}
