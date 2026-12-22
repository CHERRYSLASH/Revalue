import '../../products/data/product_model.dart';

/// One person's request to buy one item.
class Deal {
  final String id;

  /// `waiting`, `accepted`, `declined` by the seller or `cancelled` by the buyer.
  /// Once sold, it is still `accepted`.
  final String status;

  /// The other person: the seller when buying, the buyer when selling.
  final String person;
  final Product product;
  final bool hasMessages;

  /// How many messages from [person] the user has not seen.
  final int unread;

  const Deal({
    required this.id,
    required this.status,
    required this.person,
    required this.product,
    this.hasMessages = false,
    this.unread = 0,
  });

  factory Deal.fromJson(Map<String, dynamic> json) => Deal(
        id: json['id'].toString(),
        status: json['status'],
        person: (json['person'] as String? ?? 'the other person').trim().split(' ').first,
        product: Product.fromJson(json['product']),
        hasMessages: json['has_messages'],
        unread: json['unread'],
      );

  bool get isWaiting => status == 'waiting';
  bool get isAccepted => status == 'accepted';
  bool get isCancelled => status == 'cancelled';
}

/// Everything the user has saved, asked for, or been asked for.
class Deals {
  final List<Product> saved;
  final List<Deal> buying;
  final List<Deal> selling;

  const Deals({this.saved = const [], this.buying = const [], this.selling = const []});

  factory Deals.fromJson(Map<String, dynamic> json) => Deals(
        saved: [for (final product in json['saved']) Product.fromJson(product)],
        buying: [for (final deal in json['buying']) Deal.fromJson(deal)],
        selling: [for (final deal in json['selling']) Deal.fromJson(deal)],
      );

  bool isSaved(Product product) => saved.any((other) => other.id == product.id);

  /// The user's own request for [product], unless that has ended.
  Deal? requestFor(Product product) =>
      buying.where((deal) => deal.product.id == product.id && (deal.isWaiting || deal.isAccepted)).firstOrNull;

  /// Who the user has reserved their own [product] for.
  Deal? reservationOf(Product product) => selling
      .where((deal) => deal.product.id == product.id && deal.isAccepted && !deal.product.isSold)
      .firstOrNull;

  /// How many requests the user still has to answer, for one [product] or for all.
  int toAnswer([Product? product]) =>
      selling.where((deal) => deal.isWaiting && (product == null || deal.product.id == product.id)).length;

  static int unreadIn(List<Deal> deals) => deals.fold(0, (sum, deal) => sum + deal.unread);
}
