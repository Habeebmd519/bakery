import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_state.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  late final TextEditingController searchController;

  String searchQuery = '';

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
    final state = context.watch<AppState>();

    final filteredProducts = state.products.where((product) {
      return product.name.toLowerCase().contains(
        searchQuery.trim().toLowerCase(),
      );
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Product management',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(context, state),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),

      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Manage product names, categories, units, weights and selling prices. '
            'Archived products remain available in old ledger records.',
            style: TextStyle(color: Colors.black54, height: 1.4),
          ),

          const SizedBox(height: 16),

          // SEARCH BAR
          TextField(
            controller: searchController,
            onChanged: (value) {
              setState(() {
                searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search products by name...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();

                        setState(() {
                          searchQuery = '';
                        });
                      },
                    ),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFEDE7E0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFF9D482A),
                  width: 1.5,
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // PRODUCT COUNT
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Products',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '${filteredProducts.length} items',
                style: const TextStyle(
                  color: Colors.black54,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // EMPTY STATE
          if (filteredProducts.isEmpty)
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFEDE7E0)),
              ),
              child: Column(
                children: [
                  Icon(
                    searchQuery.isEmpty
                        ? Icons.inventory_2_outlined
                        : Icons.search_off,
                    size: 36,
                    color: Colors.black38,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    searchQuery.isEmpty
                        ? 'No active products.'
                        : 'No products found.',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    searchQuery.isEmpty
                        ? 'Tap Add product to create your first product.'
                        : 'Try searching with another product name.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            )
          // FILTERED PRODUCT LIST
          else
            ...filteredProducts.map(
              (product) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),

                  title: Text(
                    product.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),

                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      'Selling price: ₹${product.price.toStringAsFixed(2)} / ${product.unitLabel}'
                      '${product.type == 'pkt' && product.packetWeightGrams > 0 ? ' · ${product.packetWeightGrams.toStringAsFixed(0)} g/packet' : ''}'
                      '${product.category == 'cake' && product.pieceWeightGrams > 0 ? ' · ${product.pieceWeightGrams.toStringAsFixed(0)} g/cake' : ''}',
                    ),
                  ),

                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFF8EEE8),
                    child: Icon(
                      Icons.bakery_dining_outlined,
                      color: Color(0xFF9D482A),
                    ),
                  ),

                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') {
                        await _openEditor(context, state, product: product);
                      }

                      if (value == 'archive') {
                        await _archiveProduct(context, state, product);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Row(
                          children: [
                            Icon(Icons.edit_outlined, size: 19),
                            SizedBox(width: 10),
                            Text('Edit'),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'archive',
                        child: Row(
                          children: [
                            Icon(
                              Icons.archive_outlined,
                              size: 19,
                              color: Colors.red,
                            ),
                            SizedBox(width: 10),
                            Text('Delete / archive'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 90),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // ARCHIVE PRODUCT
  // --------------------------------------------------

  Future<void> _archiveProduct(
    BuildContext context,
    AppState state,
    Product product,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Archive product?'),
          content: Text(
            '"${product.name}" will be hidden from new entries. '
            'Existing ledger records will be preserved.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Archive'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirm != true) return;

    try {
      await state.archiveProduct(product);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${product.name} archived successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not archive product: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // --------------------------------------------------
  // ADD / EDIT PRODUCT
  // --------------------------------------------------

  Future<void> _openEditor(
    BuildContext context,
    AppState state, {
    Product? product,
  }) async {
    final result = await showDialog<ProductFormResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return ProductEditorDialog(product: product);
      },
    );

    if (!mounted || result == null) return;

    try {
      if (product == null) {
        await state.addProduct(
          result.name,
          price: result.price,
          type: result.type,
          category: result.category,
          packetWeightGrams: result.packetWeightGrams,
          pieceWeightGrams: result.pieceWeightGrams,
        );
      } else {
        await state.saveProduct(
          product,
          name: result.name,
          price: result.price,
          type: result.type,
          category: result.category,
          packetWeightGrams: result.packetWeightGrams,
          pieceWeightGrams: result.pieceWeightGrams,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            product == null
                ? 'Product added successfully.'
                : 'Product updated successfully.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save product: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// ==================================================
// PRODUCT FORM RESULT
// ==================================================

class ProductFormResult {
  final String name;
  final double price;
  final String type;
  final String category;
  final double packetWeightGrams;
  final double pieceWeightGrams;

  const ProductFormResult({
    required this.name,
    required this.price,
    required this.type,
    required this.category,
    required this.packetWeightGrams,
    required this.pieceWeightGrams,
  });
}

// ==================================================
// PRODUCT EDITOR DIALOG
// ==================================================

class ProductEditorDialog extends StatefulWidget {
  final Product? product;

  const ProductEditorDialog({super.key, this.product});

  @override
  State<ProductEditorDialog> createState() => _ProductEditorDialogState();
}

class _ProductEditorDialogState extends State<ProductEditorDialog> {
  late final TextEditingController nameController;
  late final TextEditingController priceController;
  late final TextEditingController packetWeightController;
  late final TextEditingController pieceWeightController;

  final formKey = GlobalKey<FormState>();

  late String type;
  late String category;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    nameController = TextEditingController(text: product?.name ?? '');

    priceController = TextEditingController(
      text: product?.price.toStringAsFixed(2) ?? '',
    );

    packetWeightController = TextEditingController(
      text: product == null || product.packetWeightGrams == 0
          ? ''
          : product.packetWeightGrams.toString(),
    );

    pieceWeightController = TextEditingController(
      text: product == null || product.pieceWeightGrams == 0
          ? ''
          : product.pieceWeightGrams.toString(),
    );

    type = product?.type ?? 'pc';
    category = product?.category ?? 'snack';
  }

  @override
  void dispose() {
    nameController.dispose();
    priceController.dispose();
    packetWeightController.dispose();
    pieceWeightController.dispose();
    super.dispose();
  }

  // --------------------------------------------------
  // SAVE FORM
  // --------------------------------------------------

  void _save() {
    if (!formKey.currentState!.validate()) return;

    final price = double.tryParse(priceController.text.trim());

    final packetWeight = type == 'pkt'
        ? double.tryParse(packetWeightController.text.trim()) ?? 0.0
        : 0.0;

    final pieceWeight = category == 'cake' && type == 'pc'
        ? double.tryParse(pieceWeightController.text.trim()) ?? 0.0
        : 0.0;

    if (price == null) return;

    Navigator.of(context).pop(
      ProductFormResult(
        name: nameController.text.trim(),
        price: price,
        type: type,
        category: category,
        packetWeightGrams: packetWeight,
        pieceWeightGrams: pieceWeight,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product == null ? 'Add product' : 'Edit product'),

      content: SizedBox(
        width: 420,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // PRODUCT NAME
                TextFormField(
                  controller: nameController,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Product name'),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a product name';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 10),

                // PRICE
                TextFormField(
                  controller: priceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Selling price (₹ per selected unit)',
                  ),
                  validator: (value) {
                    final number = double.tryParse(value ?? '');

                    if (number == null || number < 0) {
                      return 'Enter a valid price';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 10),

                // CATEGORY
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const [
                    DropdownMenuItem(value: 'snack', child: Text('Snacks')),
                    DropdownMenuItem(value: 'bakery', child: Text('Bakery')),
                    DropdownMenuItem(value: 'cake', child: Text('Cake')),
                    DropdownMenuItem(value: 'chips', child: Text('Chips')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      category = value ?? 'snack';
                    });
                  },
                ),

                const SizedBox(height: 10),

                // UNIT TYPE
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Unit type'),
                  items: const [
                    DropdownMenuItem(value: 'kg', child: Text('KG')),
                    DropdownMenuItem(value: 'pc', child: Text('PC')),
                    DropdownMenuItem(value: 'pkt', child: Text('PKT')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      type = value ?? 'pc';
                    });
                  },
                ),

                // PACKET WEIGHT
                if (type == 'pkt') ...[
                  const SizedBox(height: 10),

                  TextFormField(
                    controller: packetWeightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Packet weight',
                      suffixText: 'grams',
                    ),
                    validator: (value) {
                      if (type != 'pkt') return null;

                      final number = double.tryParse(value ?? '');

                      if (number == null || number <= 0) {
                        return 'Enter packet weight in grams';
                      }

                      return null;
                    },
                  ),
                ],

                // CAKE PIECE WEIGHT
                if (category == 'cake' && type == 'pc') ...[
                  const SizedBox(height: 10),

                  TextFormField(
                    controller: pieceWeightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Weight per cake',
                      suffixText: 'grams',
                      helperText: 'Example: 500 g or 1000 g',
                    ),
                    validator: (value) {
                      if (category != 'cake' || type != 'pc') {
                        return null;
                      }

                      final number = double.tryParse(value ?? '');

                      if (number == null || number <= 0) {
                        return 'Enter cake weight in grams';
                      }

                      return null;
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),

        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
