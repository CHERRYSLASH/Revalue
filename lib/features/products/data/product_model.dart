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
    List<String>? photos,
  }) : photos = photos ?? [imageUrl];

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
    );
  }

  /// Uploaded photos come as a path on the server.
  static String _fullUrl(String url) => url.startsWith('/') ? '$serverUrl$url' : url;
}
