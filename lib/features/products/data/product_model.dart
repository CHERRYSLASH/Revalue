import '../../../server.dart';

class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final int stock;
  final String imageUrl;

  /// All photos; [imageUrl] is the first.
  final List<String> photos;
  final String? size;
  final String? condition;
  final double? originalPrice;
  final String? sellerName;

  /// The seller's account. Null for the sample products.
  final int? sellerId;

  /// How many items the seller has sold.
  final int sellerSold;
  String get sellerRecord => sellerSold == 1 ? '1 item sold' : '$sellerSold items sold';

  /// `for_sale`, `reserved` or `sold`.
  final String status;

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.stock,
    required this.imageUrl,
    this.size,
    this.condition,
    this.originalPrice,
    this.sellerName,
    this.sellerId,
    this.sellerSold = 0,
    this.status = 'for_sale',
    List<String>? photos,
  }) : photos = photos ?? [imageUrl];

  bool get isForSale => status == 'for_sale';
  bool get isReserved => status == 'reserved';
  bool get isSold => status == 'sold';

  /// Sample products have nobody to ask.
  bool get canBeRequested => isForSale && sellerId != null;

  bool isSoldBy(int? userId) => userId != null && userId == sellerId;

  /// For example "Size M, like new". Empty when nothing is known.
  String get details => [
        if (size != null) 'Size $size',
        if (condition != null) size == null ? condition! : condition!.toLowerCase(),
      ].join(', ');

  /// How much less this costs than it did new.
  double get saving {
    final original = originalPrice;
    return original != null && original > price ? original - price : 0;
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final photos = [for (final path in json['photos'] ?? []) _fullUrl(path)];

    return Product(
      id: json['id'].toString(), 
      name: json['name'],
      description: json['description'] ?? '',
      price: (json['price'] as num).toDouble(),
      stock: json['stock'] ?? 0,
      imageUrl: _fullUrl(json['image_url'] ?? ''),
      photos: photos.isEmpty ? null : photos,
      size: json['size'],
      condition: json['condition'],
      originalPrice: (json['original_price'] as num?)?.toDouble(),
      sellerName: json['seller_name'],
      sellerId: json['seller_id'],
      sellerSold: json['seller_sold'] ?? 0,
      status: json['status'] ?? 'for_sale',
    );
  }

  /// Uploaded photos come as a path on the server.
  static String _fullUrl(String url) => url.startsWith('/') ? '$serverUrl$url' : url;
}
