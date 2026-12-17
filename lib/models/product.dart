class Product {
  final int? id;
  final String name;
  final double price;
  final bool active;
  final String category;
  /// Supported values: kg, pc, pkt.
  final String type;
  /// For packaged goods, e.g. 300 means a 300 g packet.
  final double packetWeightGrams;
  /// For cakes sold by piece, e.g. 500 means each cake weighs 500 g.
  final double pieceWeightGrams;

  const Product({
    this.id,
    required this.name,
    this.price = 0,
    this.active = true,
    this.category = 'snack',
    this.type = 'pc',
    this.packetWeightGrams = 0,
    this.pieceWeightGrams = 0,
  });

  String get unitLabel {
    switch (type.toLowerCase()) {
      case 'kg': return 'kg';
      case 'pkt': return 'pkt';
      default: return 'pc';
    }
  }

  Map<String, Object?> toMap() => {
    'id': id, 'name': name, 'price': price,
    'active': active ? 1 : 0, 'category': category, 'type': type,
    'packet_weight_grams': packetWeightGrams,
    'piece_weight_grams': pieceWeightGrams,
  };

  factory Product.fromMap(Map<String, Object?> map) => Product(
    id: map['id'] as int?,
    name: map['name'] as String,
    price: (map['price'] as num?)?.toDouble() ?? 0,
    active: (map['active'] as int? ?? 1) == 1,
    category: (map['category'] ?? 'snack').toString(),
    type: (map['type'] ?? 'pc').toString().toLowerCase(),
    packetWeightGrams: (map['packet_weight_grams'] as num?)?.toDouble() ?? 0,
    pieceWeightGrams: (map['piece_weight_grams'] as num?)?.toDouble() ?? 0,
  );
}
