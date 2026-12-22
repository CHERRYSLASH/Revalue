import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../auth/blocs/auth_bloc.dart';
import '../../auth/blocs/auth_state.dart';
import '../../saved/blocs/saved_cubit.dart';
import '../blocs/product_bloc.dart';
import '../blocs/product_event.dart';
import '../data/product_model.dart';

/// Everything about one item. The seller can remove it here; everyone else can save it.
class ItemScreen extends StatefulWidget {
  final Product product;

  const ItemScreen(this.product, {super.key});

  static Future<void> open(BuildContext context, Product product) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ItemScreen(product)));

  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> {
  int _photo = 0;
  bool _busy = false;

  Product get product => widget.product;

  /// Runs [action] once at a time, and shows why if it fails.
  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showAppMessage(context, '$e', status: AppColors.error);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _remove() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this item?', style: AppText.heading),
        content: const Text('It will no longer be for sale, and its photos are deleted.', style: AppText.body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Keep it')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;

    await _run(() async {
      final products = context.read<ProductBloc>();
      final saved = context.read<SavedCubit>();
      await products.repository.remoteDataSource.removeProduct(product.id);
      products.add(LoadProducts());
      saved.load();
      if (!mounted) return;
      showAppMessage(context, 'Item removed');
      Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final isMine = auth is AuthAuthenticated && product.isSoldBy(auth.userId);
    final isSaved = context.watch<SavedCubit>().state.contains(product);
    final seller = product.sellerName ?? '';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildPhotos(),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl) +
                      EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: AppText.title.copyWith(fontSize: 24)),
                      const SizedBox(height: AppSpacing.sm),
                      ItemPrice(price: product.price, originalPrice: product.originalPrice, large: true),
                      const SizedBox(height: AppSpacing.lg),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          if (product.size != null) _buildFact('Size ${product.size}'),
                          if (product.condition != null)
                            _buildFact(product.condition == 'Good' ? 'Good condition' : product.condition!),
                        ],
                      ),
                      if (product.description.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          product.description,
                          style: AppText.body.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w300,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (seller.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        Row(
                          children: [
                            InitialAvatar(seller, size: 48, color: AppColors.surfaceHigh),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(child: Text(isMine ? 'You' : seller, style: AppText.label.copyWith(fontSize: 15))),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildRoundButton(Icons.arrow_back, 'Back', () => Navigator.pop(context)),
                  if (!isMine)
                    _buildRoundButton(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      isSaved ? 'Remove from saved' : 'Save',
                      _busy ? null : () => _run(() => context.read<SavedCubit>().toggle(product)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: isMine
          ? SafeArea(
              minimum: const EdgeInsets.all(AppSpacing.xl),
              child: DestructiveButton(label: 'Remove item', onPressed: _busy ? null : _remove),
            )
          : null,
    );
  }

  Widget _buildPhotos() {
    final photos = product.photos;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppRadius.large)),
      child: SizedBox(
        height: min(416, MediaQuery.sizeOf(context).height / 2),
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            PageView(
              onPageChanged: (index) => setState(() => _photo = index),
              children: [
                for (final (index, url) in photos.indexed)
                  Semantics(
                    image: true,
                    label: 'Photo ${index + 1} of ${photos.length}',
                    child: ItemPhoto(url),
                  ),
              ],
            ),
            if (photos.length > 1)
              Container(
                margin: const EdgeInsets.all(AppSpacing.md),
                padding: const EdgeInsets.all(6),
                decoration: const ShapeDecoration(color: AppColors.surface, shape: StadiumBorder()),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    for (var i = 0; i < photos.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: i == _photo ? 20 : 6,
                        height: 6,
                        decoration: ShapeDecoration(
                          color: i == _photo ? AppColors.primary : AppColors.outline,
                          shape: const StadiumBorder(),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFact(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: AppSpacing.sm),
        decoration: const ShapeDecoration(color: AppColors.surface, shape: StadiumBorder()),
        child: Text(text, style: AppText.label.copyWith(fontWeight: FontWeight.w400, color: AppColors.textSecondary)),
      );

  Widget _buildRoundButton(IconData icon, String label, VoidCallback? onPressed) => IconButton(
        icon: Icon(icon),
        tooltip: label,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: const Size.square(48),
          backgroundColor: AppColors.surface,
          disabledBackgroundColor: AppColors.surface,
        ),
      );
}
