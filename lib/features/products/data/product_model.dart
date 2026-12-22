class Product {
  final String id;
  final String name;
  final String description;
  final double price;
  final int stock;
  final String imageUrl;
  final String? size;
  final String? condition;
  final double? originalPrice;
  final String? sellerName;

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
  });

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
    return Product(
      id: json['id'].toString(), 
      name: json['name'],
      description: json['description'] ?? '',
      price: (json['price'] as num).toDouble(),
      stock: json['stock'] ?? 0,
      imageUrl: json['image_url'] ?? '',
      size: json['size'],
      condition: json['condition'],
      originalPrice: (json['original_price'] as num?)?.toDouble(),
      sellerName: json['seller_name'],
    );
  }
}
