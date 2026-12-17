import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/app_state.dart';
import '../models/product.dart';
import '../widgets/section_title.dart';

class ProductionLedgerScreen extends StatefulWidget {
  const ProductionLedgerScreen({super.key});

  @override
  State<ProductionLedgerScreen> createState() => _ProductionLedgerScreenState();
}

class _ProductionLedgerScreenState extends State<ProductionLedgerScreen> {
  final searchController = TextEditingController();
  String query = '';

  static const Color primaryColor = Color(0xFF9D482A);

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final productionRows = state.entries
        .where((e) => e.produced > 0)
        .where((e) => e.productName.toLowerCase().contains(query.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          'Production ledger',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _dateHeader(context, state),
          const SizedBox(height: 20),

          const SectionTitle(
            title: 'Production entries',
            subtitle: 'Add each product baked today',
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openTextImport(context, state),
                  icon: const Icon(Icons.content_paste_outlined),
                  label: const Text('Paste WhatsApp text'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: primaryColor),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.icon(
                onPressed: () => _addEntry(context, state),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add item'),
              ),
            ],
          ),

          const SizedBox(height: 14),

          TextField(
            controller: searchController,
            onChanged: (v) => setState(() => query = v),
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        searchController.clear();
                        setState(() => query = '');
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),

          const SizedBox(height: 12),

          if (productionRows.isEmpty)
            _empty(
              query.isEmpty
                  ? 'No production entries yet'
                  : 'No matching products',
              query.isEmpty
                  ? 'Tap “Add item” or “Paste WhatsApp text” to record production.'
                  : 'Try another product name.',
            )
          else
            ...productionRows.map(
              (e) => _entryCard(
                e.productName,
                e.produced,
                () => _editEntry(
                  context,
                  state,
                  e.productId,
                  e.productName,
                  e.produced,
                ),
              ),
            ),

          const SizedBox(height: 16),

          _totalCard(
            'Total production',
            state.totalProduced,
            Icons.bakery_dining_outlined,
          ),
        ],
      ),
    );
  }

  Widget _dateHeader(BuildContext context, AppState state) => InkWell(
    onTap: () async {
      final d = await showDatePicker(
        context: context,
        initialDate: state.selectedDate,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
      );

      if (d != null) await state.changeDate(d);
    },
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF2E5DC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_outlined, color: primaryColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LEDGER DATE',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w800,
                    color: primaryColor,
                  ),
                ),
                Text(
                  state.prettyDate,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Icon(Icons.edit_calendar_outlined, color: primaryColor),
        ],
      ),
    ),
  );

  Widget _entryCard(String name, int qty, VoidCallback edit) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      leading: CircleAvatar(
        backgroundColor: const Color(0xFFF8EEE8),
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : '?',
          style: const TextStyle(
            color: primaryColor,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: const Text('Produced quantity'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$qty',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          IconButton(
            onPressed: edit,
            icon: const Icon(Icons.edit_outlined, size: 19),
          ),
        ],
      ),
    ),
  );

  Widget _totalCard(String label, int value, IconData icon) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFF263D35),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      children: [
        Icon(icon, color: Colors.white70),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Text(
          '$value',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );

  Widget _empty(String title, String subtitle) => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFEDE7E0)),
    ),
    child: Column(
      children: [
        const Icon(
          Icons.receipt_long_outlined,
          size: 34,
          color: Colors.black38,
        ),
        const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54),
        ),
      ],
    ),
  );

  Future<void> _addEntry(BuildContext context, AppState state) async {
    await _chooseProduct(context, state);
  }

  Future<void> _editEntry(
    BuildContext context,
    AppState state,
    int id,
    String name,
    int current,
  ) async {
    final result = await showDialog<int>(
      context: context,
      builder: (_) =>
          SimpleQuantityEditDialog(productName: name, initialQuantity: current),
    );

    if (!mounted || result == null) return;

    await state.saveProduction(id, name, result);
  }

  Future<void> _chooseProduct(BuildContext context, AppState state) async {
    final alreadyAddedIds = state.entries
        .where((entry) => entry.produced > 0)
        .map((entry) => entry.productId)
        .toSet();

    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => ProductPickerSheet(
        products: state.products,
        alreadyAddedIds: alreadyAddedIds,
      ),
    );

    if (!mounted || result == null) return;

    if (result == 'add') {
      await _addProduct(context, state);
      return;
    }

    if (result is! Product) return;

    await _editProductionQuantity(context, state, result);
  }

  Future<void> _editProductionQuantity(
    BuildContext context,
    AppState state,
    Product product,
  ) async {
    final result = await showDialog<double>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: false,
      builder: (_) => ProductionQuantityDialog(
        productName: product.name,
        unit: product.type,
        category: product.category,
        pieceWeightGrams: product.pieceWeightGrams,
        initialQuantity: (state.entryFor(product.id!)?.produced ?? 0)
            .toDouble(),
      ),
    );

    if (!mounted || result == null) return;

    await state.saveProduction(product.id!, product.name, result.round());
  }

  Future<void> _addProduct(BuildContext context, AppState state) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const NewProductionProductDialog(),
    );

    if (!mounted || name == null || name.isEmpty) return;

    await state.addProduct(name);
  }

  Future<void> _openTextImport(BuildContext context, AppState state) async {
    final result = await showDialog<List<ImportedProductionItem>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductionTextImportDialog(
        products: state.products.where((p) => p.active).toList(),
        existingQuantities: {
          for (final entry in state.entries)
            if (entry.produced > 0) entry.productId: entry.produced,
        },
      ),
    );

    if (!mounted || result == null || result.isEmpty) return;

    var savedCount = 0;

    for (final item in result) {
      final product = item.product;
      if (product == null || item.ignored || product.id == null) continue;

      final existing = state.entryFor(product.id!)?.produced ?? 0;
      final newQuantity = existing + item.quantity;

      await state.saveProduction(product.id!, product.name, newQuantity);

      savedCount++;
    }

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$savedCount production item(s) imported successfully.'),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// IMPORT ITEM MODEL
// -----------------------------------------------------------------------------

class ImportedProductionItem {
  final String originalName;
  final int quantity;
  Product? product;
  bool ignored;

  ImportedProductionItem({
    required this.originalName,
    required this.quantity,
    this.product,
    this.ignored = false,
  });
}

// -----------------------------------------------------------------------------
// WHATSAPP TEXT IMPORT DIALOG
// -----------------------------------------------------------------------------

class ProductionTextImportDialog extends StatefulWidget {
  final List<Product> products;
  final Map<int, int> existingQuantities;

  const ProductionTextImportDialog({
    super.key,
    required this.products,
    required this.existingQuantities,
  });

  @override
  State<ProductionTextImportDialog> createState() =>
      _ProductionTextImportDialogState();
}

class _ProductionTextImportDialogState
    extends State<ProductionTextImportDialog> {
  final textController = TextEditingController();

  List<ImportedProductionItem> items = [];
  bool parsed = false;

  static const Color primaryColor = Color(0xFF9D482A);

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  String _cleanName(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  Product? _findProduct(String name) {
    final cleaned = _cleanName(name);

    for (final product in widget.products) {
      if (_cleanName(product.name) == cleaned) {
        return product;
      }
    }

    return null;
  }

  void _parseText() {
    final lines = textController.text.split(RegExp(r'[\n\r]+'));
    final parsedItems = <ImportedProductionItem>[];

    for (final originalLine in lines) {
      var line = originalLine.trim();

      if (line.isEmpty) continue;

      // Remove common WhatsApp bullet characters.
      line = line.replaceFirst(RegExp(r'^[•\-*]+\s*'), '');

      // Supported examples:
      // Egg Puffs - 50
      // Egg Puffs: 50 pcs
      // Egg Puffs 50
      // Bread - 20 pkt

      final match = RegExp(
        r'^(.+?)\s*(?:[-:=]\s*|\s+)(\d+(?:\.\d+)?)\s*(kg|kgs|pc|pcs|piece|pieces|pkt|pkts|packet|packets)?\s*$',
        caseSensitive: false,
      ).firstMatch(line);

      if (match == null) continue;

      final name = match.group(1)!.trim();
      final quantityText = match.group(2)!;
      final quantityDouble = double.tryParse(quantityText);

      if (name.isEmpty || quantityDouble == null) continue;

      // The current production ledger stores integer quantities.
      if (quantityDouble != quantityDouble.roundToDouble()) {
        continue;
      }

      final quantity = quantityDouble.toInt();
      if (quantity < 0) continue;

      final product = _findProduct(name);

      final existingItemIndex = parsedItems.indexWhere(
        (item) =>
            item.product != null &&
            product != null &&
            item.product!.id == product.id,
      );

      if (existingItemIndex >= 0) {
        final old = parsedItems[existingItemIndex];

        parsedItems[existingItemIndex] = ImportedProductionItem(
          originalName: old.originalName,
          quantity: old.quantity + quantity,
          product: old.product,
        );
      } else {
        parsedItems.add(
          ImportedProductionItem(
            originalName: name,
            quantity: quantity,
            product: product,
          ),
        );
      }
    }

    setState(() {
      items = parsedItems;
      parsed = true;
    });
  }

  Future<void> _matchProduct(ImportedProductionItem item) async {
    final selected = await showModalBottomSheet<Product>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ProductMatchSheet(products: widget.products),
    );

    if (selected == null) return;

    setState(() {
      item.product = selected;
      item.ignored = false;
    });
  }

  Future<void> _createProduct(ImportedProductionItem item) async {
    final create = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Create new product?'),
        content: Text(
          'Create "${item.originalName}" in your product master?\n\n'
          'Your current quick-add method creates a product with the app\'s '
          'default product settings. Please check its category, unit and price '
          'in Product Management after importing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    if (create != true || !mounted) return;

    final appState = context.read<AppState>();

    await appState.addProduct(item.originalName);

    if (!mounted) return;

    final newProduct = appState.products.where(
      (product) => _cleanName(product.name) == _cleanName(item.originalName),
    );

    if (newProduct.isNotEmpty) {
      setState(() {
        item.product = newProduct.first;
        item.ignored = false;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Product was created. Please close and reopen the import screen.',
          ),
        ),
      );
    }
  }

  void _ignoreItem(ImportedProductionItem item) {
    setState(() {
      item.ignored = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final matchedCount = items.where((i) => i.product != null).length;
    final unmatchedCount = items
        .where((i) => i.product == null && !i.ignored)
        .length;

    return AlertDialog(
      title: const Text(
        'Import production text',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!parsed) ...[
                const Text(
                  'Copy the production list from WhatsApp and paste it here.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: textController,
                  autofocus: true,
                  minLines: 8,
                  maxLines: 12,
                  decoration: const InputDecoration(
                    hintText:
                        'Egg Puffs - 50\n'
                        'Chicken Puffs - 30\n'
                        'Veg Sandwich - 20\n'
                        'Bread - 20 pkt',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'One product per line. Example: Egg Puffs - 50',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ] else ...[
                Row(
                  children: [
                    _countBadge('Matched', matchedCount, Colors.green),
                    const SizedBox(width: 8),
                    _countBadge('Unmatched', unmatchedCount, Colors.red),
                  ],
                ),
                const SizedBox(height: 14),

                if (items.isEmpty)
                  const Text(
                    'No readable product lines found. Go back and check the text format.',
                  ),

                ...items.map(_buildImportedItem),

                const SizedBox(height: 12),

                const Text(
                  'Existing production quantities will be increased by the imported quantities.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            if (parsed) {
              setState(() {
                parsed = false;
                items = [];
              });
            } else {
              Navigator.pop(context);
            }
          },
          child: Text(parsed ? 'Back' : 'Cancel'),
        ),
        if (!parsed)
          FilledButton.icon(
            onPressed: _parseText,
            icon: const Icon(Icons.find_in_page_outlined),
            label: const Text('Check products'),
          ),
        if (parsed)
          FilledButton.icon(
            onPressed:
                items.isEmpty ||
                    items.every((i) => i.ignored || i.product == null)
                ? null
                : () {
                    Navigator.pop(
                      context,
                      items
                          .where((i) => i.product != null && !i.ignored)
                          .toList(),
                    );
                  },
            icon: const Icon(Icons.check),
            label: const Text('Confirm & save'),
          ),
      ],
    );
  }

  Widget _buildImportedItem(ImportedProductionItem item) {
    final matched = item.product != null;
    final ignored = item.ignored;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: ignored
            ? Colors.grey.shade100
            : matched
            ? const Color(0xFFEAF5EC)
            : const Color(0xFFFFF0ED),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ignored
              ? Colors.grey.shade300
              : matched
              ? Colors.green.shade200
              : Colors.red.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.originalName,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '${item.quantity}',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          if (ignored)
            const Text(
              'Ignored',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            )
          else if (matched)
            Text(
              'Matched: ${item.product!.name}',
              style: const TextStyle(
                color: Colors.green,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            const Text(
              'Product not found in master',
              style: TextStyle(
                color: Colors.red,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (!ignored && !matched) ...[
            const SizedBox(height: 7),
            Wrap(
              spacing: 6,
              children: [
                TextButton.icon(
                  onPressed: () => _matchProduct(item),
                  icon: const Icon(Icons.link, size: 16),
                  label: const Text('Match existing'),
                ),
                TextButton.icon(
                  onPressed: () => _createProduct(item),
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Create'),
                ),
                TextButton(
                  onPressed: () => _ignoreItem(item),
                  child: const Text('Ignore'),
                ),
              ],
            ),
          ],
          if (matched && !ignored)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => _matchProduct(item),
                child: const Text('Change match'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _countBadge(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PRODUCT MATCH PICKER
// -----------------------------------------------------------------------------

class ProductMatchSheet extends StatefulWidget {
  final List<Product> products;

  const ProductMatchSheet({super.key, required this.products});

  @override
  State<ProductMatchSheet> createState() => _ProductMatchSheetState();
}

class _ProductMatchSheetState extends State<ProductMatchSheet> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = controller.text.trim().toLowerCase();

    final filtered = widget.products
        .where((p) => p.name.toLowerCase().contains(query))
        .toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.65,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Text(
                'Select the correct product',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search product master...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (_, index) {
                    final product = filtered[index];

                    return ListTile(
                      title: Text(product.name),
                      subtitle: Text('${product.category} · ${product.type}'),
                      trailing: const Icon(Icons.check_circle_outline),
                      onTap: () => Navigator.pop(context, product),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// MANUAL PRODUCT PICKER
// -----------------------------------------------------------------------------

class ProductPickerSheet extends StatefulWidget {
  final List<Product> products;
  final Set<int> alreadyAddedIds;

  const ProductPickerSheet({
    super.key,
    required this.products,
    required this.alreadyAddedIds,
  });

  @override
  State<ProductPickerSheet> createState() => _ProductPickerSheetState();
}

class _ProductPickerSheetState extends State<ProductPickerSheet> {
  late final TextEditingController searchController;

  static const Color primaryColor = Color(0xFF9D482A);

  @override
  void initState() {
    super.initState();
    searchController = TextEditingController();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = searchController.text.trim().toLowerCase();

    final filtered = widget.products.where((product) {
      return product.active && product.name.toLowerCase().contains(query);
    }).toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.70,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Choose a product',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: searchController,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search menu items...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.builder(
                  itemCount: filtered.length + 1,
                  itemBuilder: (context, index) {
                    if (index == filtered.length) {
                      return ListTile(
                        leading: const Icon(Icons.add_circle_outline),
                        title: const Text('Add a new product'),
                        onTap: () => Navigator.of(context).pop('add'),
                      );
                    }

                    final product = filtered[index];

                    final alreadyAdded =
                        product.id != null &&
                        widget.alreadyAddedIds.contains(product.id);

                    return Opacity(
                      opacity: alreadyAdded ? 0.48 : 1.0,
                      child: ListTile(
                        enabled: !alreadyAdded,
                        title: Text(
                          product.name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '₹${product.price.toStringAsFixed(0)} · ${product.type}'
                          '${alreadyAdded ? ' · Already added today' : ''}',
                        ),
                        trailing: alreadyAdded
                            ? TextButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(product),
                                child: const Text(
                                  'Edit',
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.add_circle_outline,
                                color: primaryColor,
                              ),
                        onTap: alreadyAdded
                            ? null
                            : () => Navigator.of(context).pop(product),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PRODUCTION QUANTITY DIALOG
// -----------------------------------------------------------------------------

class ProductionQuantityDialog extends StatefulWidget {
  final String productName;
  final String unit;
  final String category;
  final double pieceWeightGrams;
  final double initialQuantity;

  const ProductionQuantityDialog({
    super.key,
    required this.productName,
    required this.unit,
    required this.category,
    required this.pieceWeightGrams,
    required this.initialQuantity,
  });

  @override
  State<ProductionQuantityDialog> createState() =>
      _ProductionQuantityDialogState();
}

class _ProductionQuantityDialogState extends State<ProductionQuantityDialog> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialQuantity.toString());
    controller.addListener(_refreshCalculation);
  }

  void _refreshCalculation() => setState(() {});

  @override
  void dispose() {
    controller.removeListener(_refreshCalculation);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedUnit = widget.unit.toLowerCase();
    final isKg = normalizedUnit == 'kg';
    final isCake = widget.category.toLowerCase() == 'cake';
    final isCakePiece = isCake && normalizedUnit == 'pc';

    final quantity = double.tryParse(controller.text.trim()) ?? 0;
    final totalCakeWeight = quantity * widget.pieceWeightGrams;

    return AlertDialog(
      title: Text(widget.productName),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(decimal: isKg),
              decoration: InputDecoration(
                labelText: 'Produced quantity',
                suffixText: normalizedUnit == 'pkt' ? 'pkt' : normalizedUnit,
              ),
            ),
            if (isCakePiece) ...[
              const SizedBox(height: 16),
              TextFormField(
                initialValue: widget.pieceWeightGrams > 0
                    ? widget.pieceWeightGrams.toStringAsFixed(0)
                    : '',
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Weight per cake',
                  suffixText: 'grams',
                  prefixIcon: Icon(Icons.scale_outlined),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2E5DC),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL CAKE WEIGHT',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF9D482A),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${(totalCakeWeight / 1000).toStringAsFixed(2)} kg',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${quantity.toStringAsFixed(0)} cakes × '
                      '${widget.pieceWeightGrams.toStringAsFixed(0)} g',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final value = double.tryParse(controller.text.trim());

            if (value == null || value < 0) return;
            if (!isKg && value != value.roundToDouble()) return;

            if (isCakePiece && widget.pieceWeightGrams <= 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Set the weight per cake in Product Management first.',
                  ),
                ),
              );
              return;
            }

            Navigator.of(context, rootNavigator: true).pop(value);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// SMALL DIALOGS
// -----------------------------------------------------------------------------

class SimpleQuantityEditDialog extends StatefulWidget {
  final String productName;
  final int initialQuantity;

  const SimpleQuantityEditDialog({
    super.key,
    required this.productName,
    required this.initialQuantity,
  });

  @override
  State<SimpleQuantityEditDialog> createState() =>
      _SimpleQuantityEditDialogState();
}

class _SimpleQuantityEditDialogState extends State<SimpleQuantityEditDialog> {
  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.initialQuantity.toString());
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit ${widget.productName}'),
      content: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Produced quantity'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, 0),
          child: const Text('Remove'),
        ),
        FilledButton(
          onPressed: () {
            final value = int.tryParse(controller.text.trim());
            if (value == null || value < 0) return;
            Navigator.pop(context, value);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class NewProductionProductDialog extends StatefulWidget {
  const NewProductionProductDialog({super.key});

  @override
  State<NewProductionProductDialog> createState() =>
      _NewProductionProductDialogState();
}

class _NewProductionProductDialogState
    extends State<NewProductionProductDialog> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New product'),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Product name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final name = controller.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context, name);
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}
