/// Product model aligned with the Braze "products" catalog schema.
/// Braze catalog fields: id, name, price, quantity, image_url, category, description
class Product {
  final String id;
  final String name;
  final int quantity;
  final String description;
  final double price;
  final String imageUrl;
  final String category;
  

  Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageUrl,
    required this.category,
    required this.quantity,
  });

  /// Construct a Product from a Braze catalog item JSON map.
  factory Product.fromBrazeJson(Map<String, dynamic> json) {
    return Product(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      imageUrl: json['image_url']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    );
  }

  /// Shallow copy with an updated quantity — used for optimistic UI updates.
  Product copyWith({int? quantity}) {
    return Product(
      id: id,
      name: name,
      description: description,
      price: price,
      imageUrl: imageUrl,
      category: category,
      quantity: quantity ?? this.quantity,
    );
  }
}

// ──────────────────────────────────────────────────────────────────────────────
// Legacy helper kept for any other file that might import it.
// ──────────────────────────────────────────────────────────────────────────────
class IconDataData {
  final int codePoint;
  final String fontFamily;

  const IconDataData({
    required this.codePoint,
    required this.fontFamily,
  });
}