class Product {
 final String id;
 final String name;
 final String description;
 final double price;
 final int quantity;
 final String category;
 final String imageUrl;

 const Product({
 required this.id,
 required this.name,
 required this.description,
 required this.price,
 required this.quantity,
 required this.category,
 required this.imageUrl,
 });

 factory Product.fromBrazeJson(Map<String, dynamic> json) => Product(
 id: json['id']?.toString() ?? '',
 name: json['name']?.toString() ?? '',
 description: json['description']?.toString() ?? '',
 price: (json['price'] as num?)?.toDouble() ?? 0.0,
 quantity: (json['quantity'] as num?)?.toInt() ?? 0,
 category: json['category']?.toString() ?? '',
 imageUrl: json['image_url']?.toString() ?? '',
 );
}