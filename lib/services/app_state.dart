import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../models/ledger_entry.dart';
import '../models/product.dart';
import 'database_service.dart';

class AppState extends ChangeNotifier {
  final DatabaseService database;

  AppState(this.database);

  DateTime selectedDate = DateTime.now();

  List<Product> products = [];
  List<LedgerEntry> entries = [];

  bool loading = false;

  // --------------------------------------------------
  // DATE
  // --------------------------------------------------

  String get dateKey => DateFormat('yyyy-MM-dd').format(selectedDate);

  String get prettyDate => DateFormat('EEEE, d MMMM yyyy').format(selectedDate);

  // --------------------------------------------------
  // SUMMARY GETTERS
  // --------------------------------------------------

  int get totalProduced => entries.fold<int>(0, (sum, e) => sum + e.produced);

  double get secondIssued =>
      entries.fold<double>(0, (sum, e) => sum + e.secondShopNet);

  double get totalWastage =>
      entries.fold<double>(0, (sum, e) => sum + e.wastage);

  double get totalIssued => secondIssued;

  double get balance => entries.fold<double>(0, (sum, e) => sum + e.balance);

  double get salmanIssued =>
      entries.fold<double>(0, (sum, e) => sum + e.salmanIssued);

  double get salmanReturned =>
      entries.fold<double>(0, (sum, e) => sum + e.salmanReturned);

  double get sharookIssued =>
      entries.fold<double>(0, (sum, e) => sum + e.sharookIssued);

  double get sharookReturned =>
      entries.fold<double>(0, (sum, e) => sum + e.sharookReturned);

  // --------------------------------------------------
  // REAL-TIME STREAM
  // --------------------------------------------------

  Stream<List<LedgerEntry>> get productionEntriesStream {
    return database.watchEntries(dateKey);
  }

  // --------------------------------------------------
  // INITIAL DATA
  // --------------------------------------------------

  Future<int> importStarterMenu() async {
    final count = await database.importStarterMenu();

    products = await database.getProducts();

    notifyListeners();

    return count;
  }

  Future<void> loadInitialData() async {
    loading = true;
    notifyListeners();

    try {
      products = await database.getProducts();
      await loadDate(selectedDate);
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  // --------------------------------------------------
  // LOAD DATE AND OPENING STOCK
  // --------------------------------------------------

  Future<void> loadDate(DateTime date) async {
    selectedDate = DateTime(date.year, date.month, date.day);

    loading = true;
    notifyListeners();

    try {
      entries = await database.getEntries(dateKey);

      final productById = {
        for (final product in products)
          if (product.id != null) product.id!: product,
      };

      final previous = await database.getEntriesBetween(
        '2000-01-01',
        DateFormat('yyyy-MM-dd')
            .format(selectedDate.subtract(const Duration(days: 1))),
      );

      final running = <int, double>{};

      for (final row in previous.reversed) {
        final product = productById[row.productId];

        final category = (product?.category ?? row.category).toLowerCase();

        // Snacks do not carry forward.
        if (category == 'snack') continue;

        final opening = running[row.productId] ?? 0.0;

        running[row.productId] =
            opening + row.produced - row.secondShopNet - row.wastage;
      }

      entries = entries.map((row) {
        final product = productById[row.productId];

        final category = (product?.category ?? row.category).toLowerCase();

        return row.copyWith(
          openingStock: category == 'snack'
              ? 0
              : (running[row.productId] ?? 0.0).round(),
          category: category,
        );
      }).toList();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> changeDate(DateTime date) async {
    await loadDate(date);
  }

  // --------------------------------------------------
  // FIND ENTRY
  // --------------------------------------------------

  LedgerEntry? entryFor(int productId) {
    for (final entry in entries) {
      if (entry.productId == productId) {
        return entry;
      }
    }

    return null;
  }

  // --------------------------------------------------
  // FIND PRODUCT
  // --------------------------------------------------

  Product? productFor(int productId) {
    for (final product in products) {
      if (product.id == productId) return product;
    }

    return null;
  }

  // --------------------------------------------------
  // SAVE PRODUCTION
  // --------------------------------------------------

  Future<void> saveProduction(
    int productId,
    String productName,
    int quantity,
  ) async {
    final old = entryFor(productId);

    final product = products.firstWhere((p) => p.id == productId);

    await database.saveEntry(
      LedgerEntry(
        dateKey: dateKey,
        productId: productId,
        productName: productName,
        produced: quantity,
        openingStock: old?.openingStock ?? 0,
        category: old?.category ?? product.category,
        secondShop: old?.secondShop ?? 0,
        wastage: old?.wastage ?? 0,
        salmanIssued: old?.salmanIssued ?? 0,
        salmanReturned: old?.salmanReturned ?? 0,
        sharookIssued: old?.sharookIssued ?? 0,
        sharookReturned: old?.sharookReturned ?? 0,
      ),
    );

    await refresh();
  }

  // --------------------------------------------------
  // SAVE ISSUE AND RETURN
  // --------------------------------------------------

  Future<void> saveIssue(
    int productId,
    String productName, {
    required String section,
    required double issued,
    required double returned,
  }) async {
    final old = entryFor(productId);

    final product = products.firstWhere((p) => p.id == productId);

    await database.saveEntry(
      LedgerEntry(
        dateKey: dateKey,
        productId: productId,
        productName: productName,
        produced: old?.produced ?? 0,
        openingStock: old?.openingStock ?? 0,
        category: old?.category ?? product.category,
        secondShop: old?.secondShop ?? 0,
        wastage: old?.wastage ?? 0,

        salmanIssued: section == 'Salman' ? issued : old?.salmanIssued ?? 0,

        salmanReturned: section == 'Salman'
            ? returned
            : old?.salmanReturned ?? 0,

        sharookIssued: section == 'Sharook' ? issued : old?.sharookIssued ?? 0,

        sharookReturned: section == 'Sharook'
            ? returned
            : old?.sharookReturned ?? 0,
      ),
    );

    await refresh();
  }

  // --------------------------------------------------
  // SAVE WASTAGE
  // --------------------------------------------------

  Future<void> saveWastage(
    int productId,
    String productName,
    double wastage,
  ) async {
    final old = entryFor(productId);

    final product = products.firstWhere((p) => p.id == productId);

    await database.saveEntry(
      LedgerEntry(
        dateKey: dateKey,
        productId: productId,
        productName: productName,
        produced: old?.produced ?? 0,
        openingStock: old?.openingStock ?? 0,
        category: old?.category ?? product.category,
        secondShop: old?.secondShop ?? 0,
        wastage: wastage,
        salmanIssued: old?.salmanIssued ?? 0,
        salmanReturned: old?.salmanReturned ?? 0,
        sharookIssued: old?.sharookIssued ?? 0,
        sharookReturned: old?.sharookReturned ?? 0,
      ),
    );

    await refresh();
  }

  // --------------------------------------------------
  // DELETE ENTRY
  // --------------------------------------------------

  Future<void> removeProductEntry(int productId) async {
    await database.deleteEntry(dateKey, productId);
    await refresh();
  }

  // --------------------------------------------------
  // PRODUCT MANAGEMENT
  // --------------------------------------------------

  Future<void> addProduct(
    String name, {
    double price = 0,
    String type = 'pc',
    String category = 'snack',
    double packetWeightGrams = 0,
    double pieceWeightGrams = 0,
  }) async {
    await database.saveProduct(
      name: name,
      price: price,
      type: type,
      category: category,
      packetWeightGrams: packetWeightGrams,
      pieceWeightGrams: pieceWeightGrams,
    );

    products = await database.getProducts();

    notifyListeners();
  }

  Future<void> saveProduct(
    Product product, {
    required String name,
    required double price,
    String? type,
    String? category,
    double? packetWeightGrams,
    double? pieceWeightGrams,
  }) async {
    await database.saveProduct(
      id: product.id,
      name: name,
      price: price,
      active: product.active,
      type: type ?? product.type,
      category: category ?? product.category,
      packetWeightGrams: packetWeightGrams ?? product.packetWeightGrams,
      pieceWeightGrams: pieceWeightGrams ?? product.pieceWeightGrams,
    );

    products = await database.getProducts();

    notifyListeners();
  }

  Future<void> archiveProduct(Product product) async {
    await database.setProductActive(product, false);

    products = await database.getProducts();

    notifyListeners();
  }

  // --------------------------------------------------
  // REFRESH
  // --------------------------------------------------

  Future<void> refresh() async {
    await loadDate(selectedDate);
  }

  // --------------------------------------------------
  // REPORTS
  // --------------------------------------------------

  Future<List<LedgerEntry>> entriesForRange(DateTime from, DateTime to) {
    return database.getEntriesBetween(
      DateFormat('yyyy-MM-dd').format(from),
      DateFormat('yyyy-MM-dd').format(to),
    );
  }

  Future<List<String>> getLedgerDates() {
    return database.getDates();
  }
}
