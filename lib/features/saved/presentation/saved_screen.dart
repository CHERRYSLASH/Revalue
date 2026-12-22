import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../../theme/photo_tint.dart';
import '../../products/data/product_model.dart';
import '../../products/presentation/item_screen.dart';
import '../../products/presentation/navbar.dart';
import '../blocs/saved_cubit.dart';

/// Opens the saved items.
class SavedButton extends StatelessWidget {
  const SavedButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.bookmarks_outlined),
      tooltip: 'Saved items',
      onPressed: () async {
        // An item saved earlier may have been removed by its seller since.
        context.read<SavedCubit>().load();
        final goToRack = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (context) => const SavedScreen()),
        );
        if (goToRack == true && context.mounted) MainNavigationShell.showRack(context);
      },
    );
  }
}

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SavedCubit>().state;
    final products = state.products;

    return Scaffold(
      appBar: AppBar(title: const Text('Saved items'), titleSpacing: 0),
      body: products == null
          ? state.error == null
                ? const Center(child: CircularProgressIndicator())
                : _buildNotice(
                    title: 'Your saved items did not load',
                    text: state.error!,
                    button: 'Try again',
                    onPressed: context.read<SavedCubit>().load,
                  )
          : products.isEmpty
          ? _buildNotice(
              title: 'Nothing saved yet',
              text: 'Open an item and tap the bookmark to keep it here.',
              button: 'Go to my rack',
              onPressed: () => Navigator.pop(context, true),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
              itemCount: products.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _buildItem(context, products[index]),
            ),
    );
  }

  Future<void> _unsave(BuildContext context, Product product) async {
    try {
      await context.read<SavedCubit>().toggle(product);
    } catch (e) {
      if (context.mounted) showAppMessage(context, '$e', status: AppColors.error);
    }
  }

  Widget _buildNotice({
    required String title,
    required String text,
    required String button,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            const Icon(Icons.checkroom, size: 112, color: AppColors.textSecondary),
            const SizedBox(height: AppSpacing.sm),
            Text(title, style: AppText.title, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.sm),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(label: button, onPressed: onPressed),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, Product product) {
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
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => ItemScreen.open(context, product),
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
                        Text(product.name, style: AppText.label.copyWith(fontSize: 15)),
                        if (product.details.isNotEmpty) Text(product.details, style: secondary),
                        if (seller != null) Text('From $seller', style: secondary),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ItemPrice(price: product.price, originalPrice: product.originalPrice),
                            TextButton(
                              onPressed: () => _unsave(context, product),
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
        ),
      ),
    );
  }
}
