import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../auth/blocs/auth_bloc.dart';
import '../../auth/blocs/auth_event.dart';
import '../../auth/blocs/auth_state.dart';
import '../../deals/blocs/deals_cubit.dart';
import '../../deals/presentation/sale_status.dart';
import '../blocs/product_bloc.dart';
import '../blocs/product_state.dart';
import '../data/product_model.dart';
import 'item_card.dart';
import 'navbar.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final (name, userId, isStudent) =
        auth is AuthAuthenticated ? (auth.name, auth.userId, auth.isStudent) : ('', null, false);
    final products = context.watch<ProductBloc>().state;

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xl, AppSpacing.md, AppSpacing.xl),
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Row(
                    children: [
                      InitialAvatar(name, size: 92),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: AppText.title),
                            if (isStudent)
                              Row(
                                spacing: 6,
                                children: [
                                  const Icon(Icons.check, size: 18, color: AppColors.success),
                                  Expanded(
                                    child: Text(
                                      'Student email confirmed',
                                      style: AppText.label.copyWith(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.md),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Your items', style: AppText.heading),
                      TextButton.icon(
                        onPressed: () => MainNavigationShell.sell(context),
                        icon: const Icon(Icons.add, size: AppSizes.iconMd),
                        label: const Text('Sell an item'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ..._buildItems(context, products, userId),
                const SizedBox(height: AppSpacing.xl),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: DestructiveButton(
                    label: 'Log out',
                    // Deletes the saved login and returns to the login screen.
                    onPressed: () => context.read<AuthBloc>().add(LogoutRequested()),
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

  List<Widget> _buildItems(BuildContext context, ProductState state, int? userId) {
    Widget message(String text) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(text, style: AppText.body.copyWith(color: AppColors.textSecondary)),
        );

    if (state is ProductError) return [message('Your items could not be loaded.')];
    if (state is! ProductLoaded) return [const Center(child: CircularProgressIndicator())];

    final List<Product> mine = [for (final product in state.products) if (product.isSoldBy(userId)) product];
    final deals = context.watch<DealsCubit>().state.deals;
    String? note(Product product) => saleStatus(product, deals, isMine: true)?.$2;
    if (mine.isEmpty) return [message('Things you sell will show up here.')];
    return [
      if (ItemCardRow.fits(context))
        for (var i = 0; i < mine.length; i += 2) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          ItemCardRow(mine.skip(i).take(2).toList(), columns: 2, noteFor: note),
        ]
      else
        for (final product in mine)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: ItemCard(product, large: true, note: note(product)),
          ),
    ];
  }
}
