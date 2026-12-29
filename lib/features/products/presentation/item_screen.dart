import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../auth/blocs/auth_bloc.dart';
import '../../auth/blocs/auth_state.dart';
import '../../deals/blocs/deals_cubit.dart';
import '../../deals/data/deal_model.dart';
import '../../deals/presentation/questions.dart';
import '../../deals/presentation/sale_status.dart';
import '../blocs/product_bloc.dart';
import '../blocs/product_state.dart';
import '../data/product_data_source.dart';
import '../data/product_model.dart';

/// Everything about one item. The seller can remove it here; everyone else can save it or ask to buy it.
class ItemScreen extends StatefulWidget {
  final Product product;

  const ItemScreen(this.product, {super.key});

  static Future<void> open(BuildContext context, Product product) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ItemScreen(product)));

  @override
  State<ItemScreen> createState() => _ItemScreenState();
}

class _ItemScreenState extends State<ItemScreen> with BusyState {
  int _photo = 0;

  Future<void> _remove() async {
    const question = Question(
      title: 'Remove this item?',
      text: 'It will no longer be for sale, and its photos are deleted.',
      no: 'Keep it',
      yes: 'Remove',
      isDestructive: true,
    );
    if (!await question.ask(context) || !mounted) return;
    if (!await _act((source) => source.removeProduct(widget.product.id)) || !mounted) return;
    showAppMessage(context, 'Item removed');
    closePage(context);
  }

  Future<void> _request(String seller) async {
    final sent = await _act((source) => source.requestItem(widget.product.id));
    if (sent && mounted) showAppMessage(context, 'Request sent to $seller', status: AppColors.success);
  }

  Future<void> _cancel(Deal request) async {
    if (request.isAccepted && !await giveUpReservation(request.person).ask(context)) return;
    if (mounted) await _act((source) => source.cancelRequest(widget.product.id));
  }

  Future<void> _cancelReservation(Deal reservation) async {
    if (!await cancelReservation(reservation.person).ask(context) || !mounted) return;
    await _act((source) => source.answerRequest(widget.product.id, reservation.id, accept: false));
  }

  Future<bool> _act(Future<void> Function(ProductRemoteDataSource source) action) =>
      run(() => context.read<DealsCubit>().run(action));

  /// The newest version of the item, or null if it is gone. Sold items are only in the user's deals.
  Product? _newest(ProductState state, Deals deals) {
    final known = [
      if (state is ProductLoaded) ...state.products,
      ...deals.saved,
      for (final deal in [...deals.buying, ...deals.selling]) deal.product,
    ].where((other) => other.id == widget.product.id).firstOrNull;
    if (known == null) return state is ProductLoaded ? null : widget.product;
    return known.status == 'removed' ? null : known;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthBloc>().state;
    final products = context.watch<ProductBloc>().state;
    final deals = context.watch<DealsCubit>().state.deals;

    final newest = _newest(products, deals);
    final isGone = newest == null;
    final product = newest ?? widget.product;
    final isMine = auth is AuthAuthenticated && product.isSoldBy(auth.userId);
    final isSaved = deals.isSaved(product);
    final status = isGone
        ? (AppColors.outline, 'No longer available')
        : saleStatus(product, deals, isMine: isMine);
    final action = isGone
        ? null
        : _buildAction(
            product,
            deals.requestFor(product),
            deals.reservationOf(product),
            isMine: isMine,
          );
    final seller = product.sellerName ?? '';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildPhotos(product.photos),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl) +
                      EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: AppText.title.copyWith(fontSize: 24)),
                      const SizedBox(height: AppSpacing.sm),
                      ItemPrice(price: product.price, originalPrice: product.originalPrice, large: true),
                      if (status case (final color, final text)) ...[
                        const SizedBox(height: AppSpacing.sm),
                        StatusLine(color, text),
                      ],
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(isMine ? 'You' : seller, style: AppText.label.copyWith(fontSize: 15)),
                                  if (product.sellerSold > 0)
                                    Text(
                                      product.sellerRecord,
                                      style: AppText.caption.copyWith(color: AppColors.textSecondary),
                                    ),
                                ],
                              ),
                            ),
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
                  if (!isMine && !isGone)
                    _buildRoundButton(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      isSaved ? 'Remove from saved' : 'Save',
                      isBusy ? null : () => _act((source) => source.setSaved(product.id, !isSaved)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          action == null ? null : SafeArea(minimum: const EdgeInsets.all(AppSpacing.xl), child: action),
    );
  }

  /// The one thing to do here, if there is one.
  Widget? _buildAction(Product product, Deal? request, Deal? reservation, {required bool isMine}) {
    if (isMine) {
      if (product.isForSale) {
        return DestructiveButton(label: 'Remove item', onPressed: isBusy ? null : _remove);
      }
      return reservation == null
          ? null
          : DestructiveButton(
              label: 'Cancel reservation',
              onPressed: isBusy ? null : () => _cancelReservation(reservation),
            );
    }
    if (request != null) {
      return product.isSold
          ? null
          : DestructiveButton(label: 'Cancel request', onPressed: isBusy ? null : () => _cancel(request));
    }
    if (!product.canBeRequested) return null;
    final seller = (product.sellerName ?? 'the seller').split(' ').first;
    return PrimaryButton(label: 'Request to buy', onPressed: () => _request(seller), isLoading: isBusy);
  }

  Widget _buildPhotos(List<String> photos) {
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
