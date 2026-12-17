import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ledger_entry.dart';
import '../models/product.dart';

typedef _MenuItem = ({
  String name,
  double price,
  String category,
  String type,
  double packetWeightGrams,
  double pieceWeightGrams,
});

/// Firestore-backed DatabaseService.
///
/// Collections:
/// menu/{PRODUCT DOC}
/// daily_ledgers/{yyyy-MM-dd}/entries/{productId}
class DatabaseService {
  DatabaseService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  final Map<int, String> _productDocIds = {};

  CollectionReference<Map<String, dynamic>> get _menu =>
      _firestore.collection('menu');

  CollectionReference<Map<String, dynamic>> get _days =>
      _firestore.collection('daily_ledgers');

  Future<void> init() async {
    await _menu.limit(1).get();
  }

  // --------------------------------------------------
  // PRODUCT HELPERS
  // --------------------------------------------------

  String _docIdForName(String name) {
    return name.trim().toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  int _stableId(String docId) {
    var hash = 0x811c9dc5;

    for (final unit in docId.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0x7fffffff;
    }

    return hash == 0 ? 1 : hash;
  }

  _MenuItem _item(
    String name,
    double price,
    String category,
    String type, {
    double packetWeight = 0,
    double pieceWeight = 0,
  }) {
    return (
      name: name,
      price: price,
      category: category,
      type: type,
      packetWeightGrams: packetWeight,
      pieceWeightGrams: pieceWeight,
    );
  }

  // --------------------------------------------------
  // GET PRODUCTS
  // --------------------------------------------------

  Future<List<Product>> getProducts({bool activeOnly = true}) async {
    final snap = await _menu.get();

    final products = <Product>[];

    _productDocIds.clear();

    for (final doc in snap.docs) {
      final data = doc.data();

      final active = data['active'] != false;

      if (activeOnly && !active) continue;

      final id = _stableId(doc.id);

      _productDocIds[id] = doc.id;

      products.add(
        Product(
          id: id,
          name: (data['name'] ?? doc.id).toString(),
          price:
              double.tryParse(
                (data['unit_price'] ?? data['price'] ?? '0').toString(),
              ) ??
              0,
          active: active,
          category: (data['category'] ?? 'snack').toString().toLowerCase(),
          type: (data['type'] ?? 'pc').toString().toLowerCase(),
          packetWeightGrams:
              (data['packet_weight_grams'] as num?)?.toDouble() ?? 0,
          pieceWeightGrams:
              (data['piece_weight_grams'] as num?)?.toDouble() ?? 0,
        ),
      );
    }

    products.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );

    return products;
  }

  // --------------------------------------------------
  // SAVE PRODUCT
  // --------------------------------------------------

  Future<void> saveProduct({
    int? id,
    required String name,
    required double price,
    bool active = true,
    String type = 'pc',
    String category = 'snack',
    double packetWeightGrams = 0,
    double pieceWeightGrams = 0,
  }) async {
    final docId = id == null
        ? _docIdForName(name)
        : (_productDocIds[id] ?? _docIdForName(name));

    final old = await _menu.doc(docId).get();

    final oldData = old.data() ?? <String, dynamic>{};

    await _menu.doc(docId).set({
      ...oldData,
      'name': name.trim(),
      'unit_price': price.toString(),
      'price': price,
      'active': active,
      'category': category.toLowerCase(),
      'type': type.toLowerCase(),
      'packet_weight_grams': packetWeightGrams,
      'piece_weight_grams': pieceWeightGrams,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    _productDocIds[_stableId(docId)] = docId;
  }

  // --------------------------------------------------
  // ARCHIVE / ACTIVATE PRODUCT
  // --------------------------------------------------

  Future<void> setProductActive(Product product, bool active) async {
    final docId = _productDocIds[product.id] ?? _docIdForName(product.name);

    await _menu.doc(docId).set({'active': active}, SetOptions(merge: true));
  }

  // --------------------------------------------------
  // IMPORT STARTER MENU
  // --------------------------------------------------

  Future<int> importStarterMenu() async {
    final items = <_MenuItem>[
      // ---------------- SNACKS ----------------

      _item('Egg Puffs', 20, 'snack', 'pc'),
      _item('Veg Puffs', 15, 'snack', 'pc'),
      _item('Chicken Puffs', 24, 'snack', 'pc'),
      _item('Chilly Chicken Puffs', 30, 'snack', 'pc'),
      _item('Chicken Mini Puffs', 10, 'snack', 'pc'),

      _item('Chicken Sandwich', 50, 'snack', 'pc'),
      _item('Veg Sandwich', 30, 'snack', 'pc'),
      _item('Egg Sandwich', 40, 'snack', 'pc'),

      _item('Veg Cutlet', 12, 'snack', 'pc'),
      _item('Chicken Cutlet', 16, 'snack', 'pc'),
      _item('Fish Cutlet', 25, 'snack', 'pc'),
      _item('Chicken Finger Cutlet', 18, 'snack', 'pc'),

      _item('Chicken Roll', 24, 'snack', 'pc'),
      _item('Veg Roll', 16, 'snack', 'pc'),

      _item('Chattipathiri Chicken', 25, 'snack', 'pc'),
      _item('Chattipathiri Sweet', 25, 'snack', 'pc'),
      _item('Kaipola', 25, 'snack', 'pc'),
      _item('Ada', 20, 'snack', 'pc'),
      _item('Kozhikatta', 15, 'snack', 'pc'),
      _item('Kandara Egg', 15, 'snack', 'pc'),
      _item('Egg Baji', 12, 'snack', 'pc'),
      _item('Sweet Porata', 20, 'snack', 'pc'),
      _item('Egg Pathari', 20, 'snack', 'pc'),

      _item('Chicken Samosa', 16, 'snack', 'pc'),
      _item('Veg Bombay Samosa', 15, 'snack', 'pc'),
      _item('Veg Kerala Samosa', 15, 'snack', 'pc'),

      _item('Masala Bonda', 15, 'snack', 'pc'),
      _item('Eugene', 15, 'snack', 'pc'),
      _item('Bread Fry', 10, 'snack', 'pc'),
      _item('Cream Bun', 10, 'snack', 'pc'),

      // ---------------- BAKERY ----------------
      _item('Bread', 35, 'bakery', 'pkt', packetWeight: 300),

      _item('Bun', 28, 'bakery', 'pkt', packetWeight: 250),

      // ---------------- CHIPS ----------------
      _item('Banana Chips', 440, 'chips', 'kg'),
      _item('Sweet Banana Round', 400, 'chips', 'kg'),
      _item('Banana Sweet', 400, 'chips', 'kg'),
      _item('Vaat Kappa', 280, 'chips', 'kg'),
      _item('Chilli Kappa Stick', 260, 'chips', 'kg'),
      _item('Masala Peanut', 260, 'chips', 'kg'),
      _item('Roast Peanut', 260, 'chips', 'kg'),
      _item('Peanut White', 260, 'chips', 'kg'),
      _item('Pakkavada', 260, 'chips', 'kg'),
      _item('Pakkavada Beetroot', 280, 'chips', 'kg'),
      _item('White Mixture', 260, 'chips', 'kg'),
      _item('Chilly Mixture', 260, 'chips', 'kg'),
      _item('Magic Stick Tomato', 280, 'chips', 'kg'),
      _item('Peanut Candy', 260, 'chips', 'kg'),
      _item('Tomato Murukku', 260, 'chips', 'kg'),
      _item('Palakka Murukku', 260, 'chips', 'kg'),
      _item('Honey Candy', 180, 'chips', 'kg'),
      _item('Unniappam', 180, 'chips', 'kg'),
      _item('Unniappam SP', 240, 'chips', 'kg'),
      _item('Butter Murukku', 260, 'chips', 'kg'),
      _item('White Kappa', 260, 'chips', 'kg'),
      _item('Chilli Kappa', 260, 'chips', 'kg'),
      _item('Potato Chips', 400, 'chips', 'kg'),
      _item('Sweet Potato Chips', 400, 'chips', 'kg'),
      _item('Beetroot Chips', 400, 'chips', 'kg'),
      _item('Pavakka Chips', 360, 'chips', 'kg'),
      _item('Cherub', 440, 'chips', 'kg'),
      _item('Jackfruit Chips', 500, 'chips', 'kg'),
      _item('Kozhalppam Mini Sweet', 225, 'chips', 'kg'),
      _item('Kozhalppam Mini Salt', 225, 'chips', 'kg'),

      _item('Kozhalappam (10 pc)', 60, 'chips', 'pkt'),

      // ---------------- CAKES ----------------
      // Each size is a separate product.
      // Quantity is recorded in PC, with weight per cake.
      ..._cakeVariants('Choco Truffle', 800),
      ..._cakeVariants('Vanilla Truffle', 800),
      ..._cakeVariants('Choco Rancho', 800),
      ..._cakeVariants('Red Velvet', 800),
      ..._cakeVariants('Caramel', 800),

      ..._cakeVariants('White Forest', 600),
      ..._cakeVariants('Black Forest', 600),

      ..._cakeVariants('Pineapple', 800),
      ..._cakeVariants('Kiwi', 800),
      ..._cakeVariants('Butter Scotch', 800),
      ..._cakeVariants('Blueberry', 800),
      ..._cakeVariants('Strawberry', 800),
    ];

    var imported = 0;

    var batch = _firestore.batch();
    var batchCount = 0;

    for (final item in items) {
      final docId = _docIdForName(item.name);

      final ref = _menu.doc(docId);

      // Do not overwrite existing products or manually edited prices.
      final existing = await ref.get();

      if (existing.exists) {
        continue;
      }

      batch.set(ref, {
        'name': item.name,
        'category': item.category,
        'type': item.type,
        'unit_price': item.price.toString(),
        'price': item.price,
        'active': true,
        'packet_weight_grams': item.packetWeightGrams,
        'piece_weight_grams': item.pieceWeightGrams,
        'created_at': FieldValue.serverTimestamp(),
      });

      imported++;
      batchCount++;

      if (batchCount >= 400) {
        await batch.commit();

        batch = _firestore.batch();
        batchCount = 0;
      }
    }

    if (batchCount > 0) {
      await batch.commit();
    }

    return imported;
  }

  // --------------------------------------------------
  // CAKE VARIANTS
  // --------------------------------------------------

  List<_MenuItem> _cakeVariants(String name, double oneKgPrice) {
    return [
      _item('$name 1kg', oneKgPrice, 'cake', 'pc', pieceWeight: 1000),
      _item('$name 500g', oneKgPrice / 2, 'cake', 'pc', pieceWeight: 500),
    ];
  }

  // --------------------------------------------------
  // GET DAILY ENTRIES
  // --------------------------------------------------

  Future<List<LedgerEntry>> getEntries(String dateKey) async {
    final snap = await _days.doc(dateKey).collection('entries').get();

    return snap.docs
        .map(
          (d) => LedgerEntry.fromMap({
            ...d.data(),
            'product_id': int.tryParse(d.id) ?? d.data()['product_id'] ?? 0,
            'date_key': dateKey,
          }),
        )
        .toList()
      ..sort(
        (a, b) =>
            a.productName.toLowerCase().compareTo(b.productName.toLowerCase()),
      );
  }

  // --------------------------------------------------
  // GET ENTRIES BETWEEN DATES
  // --------------------------------------------------

  Future<List<LedgerEntry>> getEntriesBetween(String from, String to) async {
    final days = await _days
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: from)
        .where(FieldPath.documentId, isLessThanOrEqualTo: to)
        .get();

    final result = <LedgerEntry>[];

    for (final day in days.docs) {
      result.addAll(await getEntries(day.id));
    }

    result.sort((a, b) => b.dateKey.compareTo(a.dateKey));

    return result;
  }

  // --------------------------------------------------
  // SAVE ENTRY
  // --------------------------------------------------

  Future<void> saveEntry(LedgerEntry entry) async {
    final dayRef = _days.doc(entry.dateKey);

    final entryRef = dayRef.collection('entries').doc('${entry.productId}');

    final data = entry.toMap()
      ..remove('id')
      ..remove('date_key');

    await dayRef.set({
      'date_key': entry.dateKey,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await entryRef.set(data, SetOptions(merge: true));
  }

  // --------------------------------------------------
  // DELETE ENTRY
  // --------------------------------------------------

  Future<void> deleteEntry(String dateKey, int productId) async {
    await _days.doc(dateKey).collection('entries').doc('$productId').delete();
  }

  // --------------------------------------------------
  // GET LEDGER DATES
  // --------------------------------------------------

  Future<List<String>> getDates() async {
    final snap = await _days
        .orderBy(FieldPath.documentId, descending: true)
        .get();

    return snap.docs.map((d) => d.id).toList();
  }

  // --------------------------------------------------
  // REAL-TIME LEDGER STREAM
  // --------------------------------------------------

  Stream<List<LedgerEntry>> watchEntries(String dateKey) {
    return _days.doc(dateKey).collection('entries').snapshots().map((snapshot) {
      final entries = snapshot.docs.map((doc) {
        return LedgerEntry.fromMap({
          ...doc.data(),
          'product_id': int.tryParse(doc.id) ?? doc.data()['product_id'] ?? 0,
          'date_key': dateKey,
        });
      }).toList();

      entries.sort(
        (a, b) =>
            a.productName.toLowerCase().compareTo(b.productName.toLowerCase()),
      );

      return entries;
    });
  }
}
