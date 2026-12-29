import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text.dart';
import '../../../theme/app_widgets.dart';
import '../../../theme/photo_tint.dart';
import '../../deals/blocs/deals_cubit.dart';
import '../../deals/data/deal_model.dart';
import '../../deals/presentation/questions.dart';
import '../../products/data/product_data_source.dart';
import '../../products/presentation/item_card.dart';
import '../../products/presentation/item_screen.dart';
import '../data/chat_model.dart';

/// The chat between the buyer and the seller of one item.
class ChatScreen extends StatefulWidget {
  final Deal deal;
  final bool isSelling;

  const ChatScreen(this.deal, {super.key, required this.isSelling});

  static Future<void> open(BuildContext context, Deal deal, {required bool isSelling}) async {
    final deals = context.read<DealsCubit>();
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(deal, isSelling: isSelling)),
    );
    // What was new has now been read.
    deals.load();
  }

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with BusyState {
  // shortcut: asks the server every few seconds; use WebSockets when many people chat at once.
  static const _interval = Duration(seconds: 3);
  static const _reasons = ['Rude or threatening', 'Did not turn up', 'Scam or fake item', 'Something else'];

  final _input = TextEditingController();
  final _messages = <Message>[];
  bool _isLoaded = false;
  bool _canSend = false;
  String? _error;
  late final Timer _timer;
  Future<void>? _loading;

  ProductRemoteDataSource get _source => context.read<DealsCubit>().dataSource;
  String get _person => widget.deal.person;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(_interval, (timer) {
      final state = WidgetsBinding.instance.lifecycleState;
      // Not while the phone is locked or another app is open.
      if (state != null && state != AppLifecycleState.resumed) return;
      _load();
      // The item may have been sold, which the chat itself does not tell.
      if (timer.tick % 5 == 0) context.read<DealsCubit>().load();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _input.dispose();
    super.dispose();
  }

  /// Gets new messages. Only one request runs at a time, so none is added twice.
  Future<void> _load() => _loading ??= _fetch().whenComplete(() => _loading = null);

  Future<void> _fetch() async {
    try {
      final update = await _source.fetchChat(widget.deal.id, after: _messages.lastOrNull?.id ?? 0);
      if (!mounted) return;
      if (update.canSend != (_isLoaded ? _canSend : widget.deal.isAccepted)) context.read<DealsCubit>().load();
      setState(() {
        _messages.addAll(update.messages);
        _canSend = update.canSend;
        _isLoaded = true;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    // The text stays in the field if this fails.
    if (!await run(() => _source.sendMessage(widget.deal.id, text)) || !mounted) return;
    _input.clear();
    // One that started before the message was sent would miss it.
    await _loading;
    if (mounted) await _load();
  }

  Future<void> _report() async {
    final reason = await askToChoose(context, [for (final reason in _reasons) (reason, null, reason)]);
    if (reason == null || !mounted) return;
    if (!await run(() => _source.reportPerson(widget.deal.id, reason)) || !mounted) return;
    showAppMessage(context, 'Report sent, with a copy of this chat', status: AppColors.success);
  }

  Future<void> _block() async {
    final question = Question(
      title: 'Block $_person?',
      text: 'You can no longer message each other or ask for each other\'s items. '
          'Anything reserved between you is cancelled. You cannot undo this in the app.',
      no: 'Go back',
      yes: 'Block',
      isDestructive: true,
    );
    if (!await question.ask(context) || !mounted) return;
    await _end((source) => source.blockPerson(widget.deal.id), '$_person is blocked');
  }

  Future<void> _cancel(Deal deal) async {
    final question = widget.isSelling ? cancelReservation(_person) : giveUpReservation(_person);
    if (!await question.ask(context) || !mounted) return;
    await _end(
      (source) => widget.isSelling
          ? source.answerRequest(deal.product.id, deal.id, accept: false)
          : source.cancelRequest(deal.product.id),
      'Reservation cancelled',
    );
  }

  Future<void> _end(Future<void> Function(ProductRemoteDataSource source) action, String done) async {
    if (!await run(() => context.read<DealsCubit>().run(action)) || !mounted) return;
    showAppMessage(context, done);
    closePage(context);
  }

  @override
  Widget build(BuildContext context) {
    final deals = context.watch<DealsCubit>().state.deals;
    // The newest version, as it may have been sold or cancelled since.
    final newest = (widget.isSelling ? deals.selling : deals.buying)
        .where((other) => other.id == widget.deal.id)
        .firstOrNull;
    final deal = newest ?? widget.deal;
    // The server leaves out requests that ended without any messages.
    final isAccepted = newest?.isAccepted ?? false;
    final canCancel = isAccepted && !deal.product.isSold;

    return PhotoTint(
      url: deal.product.imageUrl,
      builder: (context, tint) => Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: Row(
            children: [
              InitialAvatar(_person, size: 40, color: AppColors.surfaceHigh),
              const SizedBox(width: AppSpacing.md),
              Flexible(child: Text(_person, style: AppText.title.copyWith(fontSize: 20))),
            ],
          ),
          actionsPadding: const EdgeInsets.only(right: AppSpacing.xs),
          actions: [
            PopupMenuButton<VoidCallback>(
              tooltip: 'More',
              enabled: !isBusy,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                if (canCancel)
                  PopupMenuItem(value: () => _cancel(deal), child: const Text('Cancel reservation')),
                PopupMenuItem(value: _report, child: Text('Report $_person')),
                PopupMenuItem(value: _block, child: Text('Block $_person')),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            _buildItem(deal, tint, isAccepted: isAccepted),
            Expanded(child: _buildMessages(tint)),
            _buildBottom(),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(Deal deal, Color tint, {required bool isAccepted}) {
    final product = deal.product;
    final price = Text(formatPrice(product.price), style: AppText.heading.copyWith(fontSize: 17));
    // Beside the name, unless that leaves too little room for it.
    final priceBeside = ItemCardRow.fits(context);
    final status = isAccepted
        ? switch ((product.isSold, widget.isSelling)) {
            (true, true) => 'Sold to $_person',
            (true, false) => 'You bought this',
            (false, true) => 'Reserved for $_person',
            (false, false) => 'Reserved for you',
          }
        : deal.isWaiting
            ? 'Not reserved yet'
            : 'No longer reserved';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Material(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => ItemScreen.open(context, product),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.sm, AppSpacing.sm, 18, AppSpacing.sm),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.thumbnail),
                  child: SizedBox.square(dimension: 60, child: ItemPhoto(product.imageUrl)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.name, style: AppText.label.copyWith(fontSize: 15)),
                      if (!priceBeside) price,
                      Text(
                        status,
                        style: AppText.label.copyWith(
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (priceBeside) ...[const SizedBox(width: AppSpacing.sm), price],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessages(Color tint) {
    if (!_isLoaded) {
      return _error == null ? const Center(child: CircularProgressIndicator()) : const SizedBox.shrink();
    }

    // Newest first, as the list starts at the bottom.
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: _messages.length + 1,
      itemBuilder: (context, fromEnd) {
        final index = _messages.length - 1 - fromEnd;
        if (index < 0) {
          return _buildCaption(
            'Meet in a busy place on campus, and check the item before you pay by cash or UPI.',
          );
        }

        final message = _messages[index];
        final isNewDay = index == 0 || !DateUtils.isSameDay(_messages[index - 1].sentAt, message.sentAt);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isNewDay) _buildCaption(_dayOf(message.sentAt)),
            _buildBubble(message, tint),
          ],
        );
      },
    );
  }

  Widget _buildCaption(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl, vertical: AppSpacing.md),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppText.caption.copyWith(color: AppColors.textSecondary),
        ),
      );

  String _dayOf(DateTime time) {
    final now = DateTime.now();
    if (DateUtils.isSameDay(time, now)) return 'Today';
    if (DateUtils.isSameDay(time, DateUtils.addDaysToDate(now, -1))) return 'Yesterday';
    return MaterialLocalizations.of(context).formatMediumDate(time);
  }

  Widget _buildBubble(Message message, Color tint) {
    final isMine = message.isMine;
    const round = Radius.circular(22);
    const corner = Radius.circular(6);

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.75),
        decoration: BoxDecoration(
          color: isMine ? tint : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: round,
            topRight: round,
            bottomLeft: isMine ? round : corner,
            bottomRight: isMine ? corner : round,
          ),
        ),
        child: Text(
          message.text,
          semanticsLabel: '${isMine ? 'You' : _person}: ${message.text}',
          style: AppText.body.copyWith(fontSize: 15),
        ),
      ),
    );
  }

  Widget _buildBottom() {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.xs, AppSpacing.md, AppSpacing.md),
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          if (_error != null) StatusLine(AppColors.error, _error!),
          if (_canSend)
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: [maxLength(1000)],
                    decoration: InputDecoration(hintText: 'Message $_person'),
                  ),
                ),
                IconButton.filled(
                  onPressed: isBusy ? null : _send,
                  tooltip: 'Send',
                  icon: const Icon(Icons.send_outlined),
                  style: IconButton.styleFrom(fixedSize: const Size.square(56)),
                ),
              ],
            )
          else if (_isLoaded)
            _buildCaption('This chat is closed. You can still report $_person from the menu above.'),
        ],
      ),
    );
  }
}
