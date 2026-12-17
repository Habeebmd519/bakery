import 'dart:nativewrappers/_internal/vm/lib/ffi_native_type_patch.dart';

class LedgerEntry {
  final int? id;
  final String dateKey;
  final int productId;
  final String productName;

  // Production remains whole-number for now.
  final int produced;

  final int mainShop;
  final int secondShop;

  // Decimal quantities supported.
  final double wastage;
  final double salmanIssued;
  final double salmanReturned;
  final double sharookIssued;
  final double sharookReturned;

  final int openingStock;
  final String category;

  const LedgerEntry({
    this.id,
    required this.dateKey,
    required this.productId,
    required this.productName,
    this.produced = 0,
    this.mainShop = 0,
    this.secondShop = 0,
    this.wastage = 0,
    this.salmanIssued = 0,
    this.salmanReturned = 0,
    this.sharookIssued = 0,
    this.sharookReturned = 0,
    this.openingStock = 0,
    this.category = 'snack',
  });

  double get salmanNet => salmanIssued - salmanReturned;

  double get sharookNet => sharookIssued - sharookReturned;

  double get secondShopNet => salmanNet + sharookNet;

  double get balance => openingStock + produced - secondShopNet - wastage;

  LedgerEntry copyWith({int? openingStock, String? category}) {
    return LedgerEntry(
      id: id,
      dateKey: dateKey,
      productId: productId,
      productName: productName,
      produced: produced,
      mainShop: mainShop,
      secondShop: secondShop,
      wastage: wastage,
      salmanIssued: salmanIssued,
      salmanReturned: salmanReturned,
      sharookIssued: sharookIssued,
      sharookReturned: sharookReturned,
      openingStock: openingStock ?? this.openingStock,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'date_key': dateKey,
    'product_id': productId,
    'product_name': productName,
    'produced': produced,
    'main_shop': mainShop,
    'second_shop': secondShop,
    'wastage': wastage,
    'salman_issued': salmanIssued,
    'salman_returned': salmanReturned,
    'sharook_issued': sharookIssued,
    'sharook_returned': sharookReturned,
    'opening_stock': openingStock,
    'category': category,
  };

  factory LedgerEntry.fromMap(Map<String, dynamic> map) {
    double readDouble(dynamic value) {
      if (value is num) return value.toDouble();
      return double.tryParse(value?.toString() ?? '') ?? 0.0;
    }

    int readInt(dynamic value) {
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? 0;
    }

    return LedgerEntry(
      id: readInt(map['id']),
      dateKey: (map['date_key'] ?? '').toString(),
      productId: readInt(map['product_id']),
      productName: (map['product_name'] ?? '').toString(),

      produced: readInt(map['produced']),
      mainShop: readInt(map['main_shop']),
      secondShop: readInt(map['second_shop']),

      wastage: readDouble(map['wastage']),
      salmanIssued: readDouble(map['salman_issued']),
      salmanReturned: readDouble(map['salman_returned']),
      sharookIssued: readDouble(map['sharook_issued']),
      sharookReturned: readDouble(map['sharook_returned']),

      openingStock: readInt(map['opening_stock']),
      category: (map['category'] ?? 'snack').toString(),
    );
  }
}
