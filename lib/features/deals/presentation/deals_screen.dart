import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../../theme/photo_tint.dart';
import '../../chat/presentation/chat_screen.dart';
import '../../products/data/product_data_source.dart';
import '../../products/data/product_model.dart';
import '../../products/presentation/item_card.dart';
import '../../products/presentation/item_screen.dart';
import '../../products/presentation/navbar.dart';
import '../blocs/deals_cubit.dart';
import '../data/deal_model.dart';
import 'questions.dart';
import 'sale_status.dart';

/// Opens the user's deals. Counts the requests to answer and the messages to read.
class DealsButton extends StatelessWidget {
  const DealsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final deals = context.watch<DealsCubit>().state.deals;
    final forSeller = deals.toAnswer() + Deals.unreadIn(deals.selling);
    final forBuyer = Deals.unreadIn(deals.buying);
    final count = forSeller + forBuyer;

    return IconButton(
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count', semanticsLabel: '$count new'),
        backgroundColor: AppColors.primary,
        textColor: AppColors.onPrimary,
        child: const Icon(Icons.shopping_bag_outlined),
      ),
      tooltip: 'Your deals',
      onPressed: () async {
        context.read<DealsCubit>().load();
        final goToRack = await Navigator.push<bool>(
          context,
          MaterialPageRoute(builder: (_) => DealsScreen(
              tab: forSeller > 0
                  ? DealsScreen.selling
                  : forBuyer > 0
                      ? DealsScreen.buying
                      : DealsScreen.saved,
            )),
        );
        if (goToRack == true && context.mounted) MainNavigationShell.showRack(context);
      },
    );
  }
}

class DealsScreen extends StatefulWidget {
  static const saved = 0;
  static const buying = 1;
  static const selling = 2;

  /// The one to start with.
  final int tab;

  const DealsScreen({super.key, this.tab = saved});

  @override
  State<DealsScreen> createState() => _DealsScreenState();
}

class _DealsScreenState extends State<DealsScreen> with BusyState {
  static const _tabs = ['Saved', 'Buying', 'Selling'];
  late int _tab = widget.tab;

  /// Runs [action], after asking if there is a [question], and then shows [done].
  Future<void> _act(
    Future<void> Function(ProductRemoteDataSource source) action, {
    Question? question,
    String? done,
  }) async {
    if (question != null && !await question.ask(context)) return;
    if (!mounted) return;
    final succeeded = await run(() => context.read<DealsCubit>().run(action));
    if (succeeded && done != null && mounted) showAppMessage(context, done, status: AppColors.success);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DealsCubit>().state;

    return Scaffold(
      appBar: AppBar(title: const Text('Your deals'), titleSpacing: 0),
      body: Column(
        children: [
          PillTabs(
            labels: _tabs,
            selected: _tab,
            onSelect: (tab) {
              setState(() => _tab = tab);
              context.read<DealsCubit>().load();
            },
          ),
          Expanded(child: _buildTab(state)),
        ],
      ),
    );
  }

  Widget _buildTab(DealsState state) {
    if (!state.isLoaded) {
      if (state.error == null) return const Center(child: CircularProgressIndicator());
      return _buildNotice('Your deals did not load', state.error!, 'Try again', context.read<DealsCubit>().load);
    }

    final deals = state.deals;
    final cards = switch (_tab) {
      DealsScreen.saved => [for (final product in deals.saved) _buildSaved(product, deals)],
      DealsScreen.buying => [for (final deal in deals.buying) _buildBuying(deal)],
      _ => [for (final deal in deals.selling) _buildSelling(deal)],
    };

    if (cards.isEmpty) {
      void goToRack() => Navigator.pop(context, true);
      return switch (_tab) {
        DealsScreen.saved => _buildNotice(
            'Nothing saved yet', 'Open an item and tap the bookmark to keep it here.', 'Go to my rack', goToRack),
        DealsScreen.buying => _buildNotice(
            'No requests sent', 'Found something you like? Open it and ask to buy it.', 'Go to my rack', goToRack),
        _ => _buildNotice('No requests yet', 'When someone wants one of your items, you can answer here.', null, null),
      };
    }

    return ListView.separated(
      // Each tab starts at the top.
      key: ValueKey(_tab),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
      ),
      itemCount: cards.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, index) => cards[index],
    );
  }

  Widget _buildSaved(Product product, Deals deals) {
    final (color, text) =
        saleStatus(product, deals, isMine: false) ?? (AppColors.success, 'For sale');
    final canRequest = product.canBeRequested && deals.requestFor(product) == null;

    return _buildCard(product, color, text, [
      if (canRequest)
        ('Request to buy', true, () => _act((source) => source.requestItem(product.id), done: 'Request sent'))
      else
        ('Remove', false, () => _act((source) => source.setSaved(product.id, false))),
    ]);
  }

  /// The button that opens the chat of [deal].
  (String, bool, VoidCallback) _chat(Deal deal, {bool isMain = false, required bool isSelling}) => (
        deal.unread > 0 ? 'Chat (${deal.unread} new)' : 'Chat',
        isMain,
        () => ChatScreen.open(context, deal, isSelling: isSelling),
      );

  Widget _buildBuying(Deal deal) {
    final Deal(:product, :person) = deal;
    Future<void> cancel(ProductRemoteDataSource source) => source.cancelRequest(product.id);

    if (deal.isWaiting) {
      return _buildCard(product, AppColors.waiting, 'Waiting for $person', [
        ('Cancel request', false, () => _act(cancel)),
        if (deal.hasMessages) _chat(deal, isSelling: false),
      ]);
    }
    if (deal.isAccepted) {
      if (product.isSold) {
        return _buildCard(product, AppColors.outline, 'You bought this from $person', [
          _chat(deal, isSelling: false),
        ]);
      }
      return _buildCard(product, AppColors.success, '$person accepted', [
        _chat(deal, isMain: true, isSelling: false),
        ('Cancel', false, () => _act(cancel, question: giveUpReservation(person))),
      ]);
    }
    return _buildCard(
      product,
      AppColors.outline,
      deal.isCancelled
          ? 'You cancelled'
          : product.isForSale
              ? '$person declined'
              : 'No longer available',
      // The chat is kept, so that it can still be reported.
      [deal.hasMessages ? _chat(deal, isSelling: false) : ('Remove', false, () => _act(cancel))],
    );
  }

  Widget _buildSelling(Deal deal) {
    final Deal(:product, :person) = deal;
    Future<void> Function(ProductRemoteDataSource) answer(bool accept) =>
        (source) => source.answerRequest(product.id, deal.id, accept: accept);

    if (deal.isWaiting) {
      return _buildCard(product, AppColors.waiting, '$person wants to buy this', [
        ('Accept', true, () => _act(answer(true), done: 'Reserved for $person')),
        ('Decline', false, () => _act(answer(false))),
        if (deal.hasMessages) _chat(deal, isSelling: true),
      ]);
    }
    if (!deal.isAccepted) {
      return _buildCard(
        product,
        AppColors.outline,
        deal.isCancelled ? '$person cancelled' : 'You declined $person',
        [_chat(deal, isSelling: true)],
      );
    }
    if (product.isSold) {
      return _buildCard(product, AppColors.outline, 'Sold to $person', [_chat(deal, isSelling: true)]);
    }
    return _buildCard(product, AppColors.success, 'Reserved for $person', [
      (
        'Mark as sold',
        true,
        () => _act(
              (source) => source.markAsSold(product.id),
              question: Question(
                title: 'Did $person pay and take it?',
                text: 'You cannot undo this.',
                no: 'Not yet',
                yes: 'Mark as sold',
              ),
              done: 'Sold to $person',
            ),
      ),
      // Cancelling is in the chat and on the item's page.
      _chat(deal, isSelling: true),
    ]);
  }

  /// [actions] are a label, whether it is the main one, and what it does.
  Widget _buildCard(
    Product product,
    Color statusColor,
    String status,
    List<(String, bool, VoidCallback)> actions,
  ) {
    final buttons = [
      for (final (label, isMain, onPressed) in actions)
        ElevatedButton(
          onPressed: isBusy ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: isMain ? null : AppColors.background.withValues(alpha: 0.35),
            foregroundColor: isMain ? null : AppColors.textPrimary,
            minimumSize: const Size(0, 44),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            textStyle: AppText.label.copyWith(fontWeight: isMain ? null : FontWeight.w400),
          ),
          child: Text(label, semanticsLabel: '$label, ${product.name}', textAlign: TextAlign.center),
        ),
    ];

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
                    width: 118,
                    child: FadeOut(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      child: ItemPhoto(product.imageUrl),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(128, AppSpacing.lg, AppSpacing.md, AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpacing.xs,
                      children: [
                        Text(product.name, style: AppText.label.copyWith(fontSize: 15)),
                        Text(formatPrice(product.price), style: AppText.heading.copyWith(fontSize: 17)),
                        StatusLine(statusColor, status),
                        if (ItemCardRow.fits(context))
                          for (var i = 0; i < buttons.length; i += 2)
                            Row(
                              spacing: AppSpacing.sm,
                              children: [for (final button in buttons.skip(i).take(2)) Expanded(child: button)],
                            )
                        else
                          ...buttons,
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

  Widget _buildNotice(String title, String text, String? button, VoidCallback? onPressed) {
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
            if (button != null) ...[
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(label: button, onPressed: onPressed!),
            ],
          ],
        ),
      ),
    );
  }
}
