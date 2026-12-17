import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/product.dart';
import '../services/app_state.dart';
import '../widgets/section_title.dart';
import 'products_screen.dart';

class IssueLedgerScreen extends StatefulWidget {
  const IssueLedgerScreen({super.key});

  @override
  State<IssueLedgerScreen> createState() => _IssueLedgerScreenState();
}

class _IssueLedgerScreenState extends State<IssueLedgerScreen> {
  final searchController = TextEditingController();

  String query = '';
  String section = 'Salman';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String formatQuantity(num value) {
    final number = value.toDouble();

    if (number == number.roundToDouble()) {
      return number.toStringAsFixed(0);
    }

    return number
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    final isSalman = section == 'Salman';
    final isSharook = section == 'Sharook';
    final isMain = section == 'Main';

    final filteredEntries = state.entries.where((entry) {
      return entry.productName.toLowerCase().contains(
        query.trim().toLowerCase(),
      );
    }).toList();

    final rows = filteredEntries.where((entry) {
      if (isMain) {
        return entry.openingStock > 0 ||
            entry.produced > 0 ||
            entry.salmanIssued > 0 ||
            entry.salmanReturned > 0 ||
            entry.sharookIssued > 0 ||
            entry.sharookReturned > 0 ||
            entry.wastage > 0;
      }

      if (isSalman) {
        return entry.salmanIssued > 0 || entry.salmanReturned > 0;
      }

      return entry.sharookIssued > 0 || entry.sharookReturned > 0;
    }).toList();

    final issuedTotal = isSalman
        ? state.salmanIssued
        : isSharook
        ? state.sharookIssued
        : 0.0;

    final returnedTotal = isSalman
        ? state.salmanReturned
        : isSharook
        ? state.sharookReturned
        : 0.0;

    final mainAvailable = state.entries.fold<double>(
      0,
      (sum, entry) => sum + entry.balance + entry.wastage,
    );

    final mainWastage = state.totalWastage;
    final mainClosing = state.balance;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          'Issue ledger',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Manage products',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProductsScreen()),
              );
            },
            icon: const Icon(Icons.inventory_2_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _dateHeader(context, state),

          const SizedBox(height: 18),

          const SectionTitle(
            title: 'Shop sections',
            subtitle: 'Choose the section before entering quantities',
          ),

          const SizedBox(height: 12),

          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'Salman',
                label: Text('Salman · Snacks'),
                icon: Icon(Icons.fastfood_outlined),
              ),
              ButtonSegment(
                value: 'Sharook',
                label: Text('Sharook · Bakery'),
                icon: Icon(Icons.cake_outlined),
              ),
              ButtonSegment(
                value: 'Main',
                label: Text('Main · Shop'),
                icon: Icon(Icons.store_outlined),
              ),
            ],
            selected: {section},
            onSelectionChanged: (value) {
              setState(() {
                section = value.first;
              });
            },
          ),

          const SizedBox(height: 8),

          Text(
            isSalman
                ? 'Snacks section · Managed by Salman'
                : isSharook
                ? 'Bakery section · Managed by Sharook'
                : 'Main shop · Available stock, wastage and closing balance',
            style: const TextStyle(color: Colors.black54, fontSize: 12),
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: Text(
                  isMain ? 'Main shop stock' : 'Issue entries',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              FilledButton.icon(
                onPressed: () => _chooseProduct(context, state),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add item'),
              ),
            ],
          ),

          const SizedBox(height: 12),

          TextField(
            controller: searchController,
            onChanged: (value) {
              setState(() {
                query = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        searchController.clear();
                        setState(() {
                          query = '';
                        });
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),

          const SizedBox(height: 12),

          if (isMain)
            _mainSummaryCard(mainAvailable, mainWastage, mainClosing)
          else
            _summaryCard(issuedTotal, returnedTotal),

          const SizedBox(height: 12),

          if (rows.isEmpty)
            _emptyState()
          else if (isMain)
            ...rows.map((entry) {
              final product = state.productFor(entry.productId);
              final unit = product?.unitLabel ?? 'pc';

              return _mainEntryCard(
                context,
                state,
                entry.productId,
                entry.productName,
                entry.openingStock.toDouble(),
                entry.produced.toDouble(),
                entry.salmanNet,
                entry.sharookNet,
                entry.wastage,
                entry.balance,
                unit,
              );
            })
          else
            ...rows.map((entry) {
              final issued = isSalman
                  ? entry.salmanIssued
                  : entry.sharookIssued;

              final returned = isSalman
                  ? entry.salmanReturned
                  : entry.sharookReturned;

              final product = state.productFor(entry.productId);
              final unit = product?.unitLabel ?? 'pc';

              return _entryCard(
                context,
                state,
                entry.productId,
                entry.productName,
                issued,
                returned,
                unit,
              );
            }),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // DATE HEADER
  // --------------------------------------------------

  Widget _dateHeader(BuildContext context, AppState state) {
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: state.selectedDate,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );

        if (!mounted || date == null) return;

        await state.changeDate(date);
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF2E5DC),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined, color: Color(0xFF9D482A)),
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
                      color: Color(0xFF9D482A),
                    ),
                  ),
                  Text(
                    state.prettyDate,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const Icon(Icons.edit_calendar_outlined, color: Color(0xFF9D482A)),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // SECOND SHOP SUMMARY
  // --------------------------------------------------

  Widget _summaryCard(double issued, double returned) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF263D35),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(child: _stat('Issued', issued)),
          Expanded(child: _stat('Returned', returned)),
          Expanded(child: _stat('Net kept', issued - returned)),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // MAIN SHOP SUMMARY
  // --------------------------------------------------

  Widget _mainSummaryCard(double available, double wastage, double closing) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF263D35),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'MAIN SHOP SUMMARY',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _stat('Available', available)),
              Expanded(child: _stat('Wastage', wastage)),
              Expanded(child: _stat('Closing', closing)),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Available stock − Wastage = Closing balance',
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, double value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 11),
        ),
        const SizedBox(height: 4),
        Text(
          _format(value),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  String _format(num value) {
    final number = value.toDouble();

    if (number == number.roundToDouble()) {
      return number.toStringAsFixed(0);
    }

    return number
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  // --------------------------------------------------
  // EMPTY STATE
  // --------------------------------------------------

  Widget _emptyState() {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE7E0)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.inventory_2_outlined,
            size: 34,
            color: Colors.black38,
          ),
          const SizedBox(height: 10),
          Text(
            query.isEmpty
                ? 'No ${section.toLowerCase()} entries yet'
                : 'No matching products',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            section == 'Main'
                ? 'Add a product to record its main shop wastage.'
                : 'Use Add item to record an issue or return.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SALMAN / SHAROOK ENTRY CARD
  // --------------------------------------------------

  Widget _entryCard(
    BuildContext context,
    AppState state,
    int id,
    String name,
    double issued,
    double returned,
    String unit,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit issue / return',
                  onPressed: () {
                    _editIssue(
                      context,
                      state,
                      id,
                      name,
                      issued,
                      returned,
                      unit,
                    );
                  },
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                Text('Issued: ${_format(issued)} $unit'),
                Text('Returned: ${_format(returned)} $unit'),
                Text(
                  'Net: ${_format(issued - returned)} $unit',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // MAIN SHOP ENTRY CARD
  // --------------------------------------------------

  Widget _mainEntryCard(
    BuildContext context,
    AppState state,
    int id,
    String name,
    double opening,
    double produced,
    double salmanNet,
    double sharookNet,
    double wastage,
    double closing,
    String unit,
  ) {
    final available = opening + produced - salmanNet - sharookNet;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit damage / wastage',
                  onPressed: () {
                    _editMainWastage(context, state, id, name, wastage, unit);
                  },
                  icon: const Icon(Icons.edit_outlined),
                ),
              ],
            ),
            const Divider(),
            _stockLine('Opening stock', opening, unit),
            _stockLine('Produced', produced, unit),
            _stockLine('Salman net issue', salmanNet, unit),
            _stockLine('Sharook net issue', sharookNet, unit),
            const Divider(),
            _stockLine('Main shop available', available, unit, bold: true),
            _stockLine('Damaged / wastage', wastage, unit),
            const Divider(),
            _stockLine(
              'Closing balance',
              closing,
              unit,
              bold: true,
              color: const Color(0xFF28734B),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stockLine(
    String label,
    double value,
    String unit, {
    bool bold = false,
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: bold ? FontWeight.w800 : FontWeight.normal,
                color: color,
              ),
            ),
          ),
          Text(
            '${_format(value)} $unit',
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.normal,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // PRODUCT PICKER
  // --------------------------------------------------

  Future<void> _chooseProduct(BuildContext context, AppState state) async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      isDismissible: true,
      enableDrag: true,
      builder: (_) => IssueProductPickerSheet(products: state.products),
    );

    if (!mounted || result == null) return;

    if (result == 'manage') {
      await Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const ProductsScreen()));
      return;
    }

    if (result is! Product) return;

    final product = result;
    final old = state.entryFor(product.id!);
    final unit = product.unitLabel;

    if (section == 'Main') {
      await _editMainWastage(
        context,
        state,
        product.id!,
        product.name,
        old?.wastage ?? 0,
        unit,
      );
      return;
    }

    final currentSection = section;

    await _editIssue(
      context,
      state,
      product.id!,
      product.name,
      currentSection == 'Salman'
          ? old?.salmanIssued ?? 0
          : old?.sharookIssued ?? 0,
      currentSection == 'Salman'
          ? old?.salmanReturned ?? 0
          : old?.sharookReturned ?? 0,
      unit,
      selectedSection: currentSection,
    );
  }

  // --------------------------------------------------
  // OPEN ISSUE DIALOG
  // --------------------------------------------------

  Future<void> _editIssue(
    BuildContext context,
    AppState state,
    int id,
    String name,
    double oldIssued,
    double oldReturned,
    String unit, {
    String? selectedSection,
  }) async {
    final currentSection = selectedSection ?? section;

    final result = await showDialog<List<double>>(
      context: context,
      builder: (_) => IssueQuantityDialog(
        name: name,
        section: currentSection,
        unit: unit,
        oldIssued: oldIssued,
        oldReturned: oldReturned,
      ),
    );

    if (!mounted || result == null) return;

    await state.saveIssue(
      id,
      name,
      section: currentSection,
      issued: result[0],
      returned: result[1],
    );
  }

  // --------------------------------------------------
  // OPEN MAIN WASTAGE DIALOG
  // --------------------------------------------------

  Future<void> _editMainWastage(
    BuildContext context,
    AppState state,
    int id,
    String name,
    double oldWaste,
    String unit,
  ) async {
    final result = await showDialog<double>(
      context: context,
      builder: (_) =>
          MainWastageDialog(name: name, unit: unit, oldWastage: oldWaste),
    );

    if (!mounted || result == null) return;

    await state.saveWastage(id, name, result);
  }
}

// ==================================================
// ISSUE QUANTITY DIALOG
// ==================================================

class IssueQuantityDialog extends StatefulWidget {
  final String name;
  final String section;
  final String unit;
  final double oldIssued;
  final double oldReturned;

  const IssueQuantityDialog({
    super.key,
    required this.name,
    required this.section,
    required this.unit,
    required this.oldIssued,
    required this.oldReturned,
  });

  @override
  State<IssueQuantityDialog> createState() => _IssueQuantityDialogState();
}

class _IssueQuantityDialogState extends State<IssueQuantityDialog> {
  late final TextEditingController issuedController;
  late final TextEditingController returnedController;

  String? errorMessage;

  bool get isKg => widget.unit.toLowerCase() == 'kg';

  String format(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  @override
  void initState() {
    super.initState();

    issuedController = TextEditingController(text: format(widget.oldIssued));

    returnedController = TextEditingController(
      text: format(widget.oldReturned),
    );
  }

  @override
  void dispose() {
    issuedController.dispose();
    returnedController.dispose();
    super.dispose();
  }

  void save() {
    final issued = double.tryParse(issuedController.text.trim());
    final returned = double.tryParse(returnedController.text.trim());

    if (issued == null || returned == null || issued < 0 || returned < 0) {
      setState(() {
        errorMessage = 'Enter valid non-negative quantities.';
      });
      return;
    }

    if (!isKg && (issued % 1 != 0 || returned % 1 != 0)) {
      setState(() {
        errorMessage = 'Only whole numbers are allowed for ${widget.unit}.';
      });
      return;
    }

    if (returned > issued) {
      setState(() {
        errorMessage = 'Returned quantity cannot exceed issued quantity.';
      });
      return;
    }

    Navigator.of(context).pop([issued, returned]);
  }

  Widget quantityField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      keyboardType: isKg
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.number,
      inputFormatters: [
        isKg
            ? FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}'))
            : FilteringTextInputFormatter.digitsOnly,
      ],
      decoration: InputDecoration(
        labelText: '$label (${widget.unit})',
        hintText: isKg ? 'Example: 3.6' : 'Enter whole number',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.name} · ${widget.section}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Unit: ${widget.unit}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            quantityField('Quantity sent', issuedController),
            const SizedBox(height: 10),
            quantityField('Quantity returned', returnedController),
            if (errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: save, child: const Text('Save')),
      ],
    );
  }
}

// ==================================================
// MAIN SHOP WASTAGE DIALOG
// ==================================================

class MainWastageDialog extends StatefulWidget {
  final String name;
  final String unit;
  final double oldWastage;

  const MainWastageDialog({
    super.key,
    required this.name,
    required this.unit,
    required this.oldWastage,
  });

  @override
  State<MainWastageDialog> createState() => _MainWastageDialogState();
}

class _MainWastageDialogState extends State<MainWastageDialog> {
  late final TextEditingController controller;

  String? errorMessage;

  bool get isKg => widget.unit.toLowerCase() == 'kg';

  String format(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }

    return value
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  @override
  void initState() {
    super.initState();

    controller = TextEditingController(text: format(widget.oldWastage));
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void save() {
    final wastage = double.tryParse(controller.text.trim());

    if (wastage == null || wastage < 0) {
      setState(() {
        errorMessage = 'Enter a valid non-negative quantity.';
      });
      return;
    }

    if (!isKg && wastage % 1 != 0) {
      setState(() {
        errorMessage = 'Only whole numbers are allowed for ${widget.unit}.';
      });
      return;
    }

    Navigator.of(context).pop(wastage);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.name} · Main Shop'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter damaged / wasted quantity (${widget.unit}).',
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            autofocus: true,
            keyboardType: isKg
                ? const TextInputType.numberWithOptions(decimal: true)
                : TextInputType.number,
            inputFormatters: [
              isKg
                  ? FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,3}'))
                  : FilteringTextInputFormatter.digitsOnly,
            ],
            decoration: InputDecoration(
              labelText: 'Damaged / wastage (${widget.unit})',
              hintText: isKg ? 'Example: 0.5' : 'Enter whole number',
            ),
          ),
          if (errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              errorMessage!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: save, child: const Text('Save')),
      ],
    );
  }
}

// ==================================================
// ISSUE PRODUCT PICKER
// ==================================================

class IssueProductPickerSheet extends StatefulWidget {
  final List<Product> products;

  const IssueProductPickerSheet({super.key, required this.products});

  @override
  State<IssueProductPickerSheet> createState() =>
      _IssueProductPickerSheetState();
}

class _IssueProductPickerSheetState extends State<IssueProductPickerSheet> {
  late final TextEditingController searchController;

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
    final search = searchController.text.trim().toLowerCase();

    final filtered = widget.products.where((product) {
      return product.active && product.name.toLowerCase().contains(search);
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
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: searchController,
                autofocus: true,
                onChanged: (_) {
                  setState(() {});
                },
                decoration: const InputDecoration(
                  hintText: 'Search menu items...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: filtered.length + 1,
                  itemBuilder: (context, index) {
                    if (index == filtered.length) {
                      return ListTile(
                        leading: const Icon(Icons.add_circle_outline),
                        title: const Text('Manage / add products'),
                        onTap: () {
                          Navigator.of(context).pop('manage');
                        },
                      );
                    }

                    final product = filtered[index];

                    return ListTile(
                      title: Text(product.name),
                      subtitle: Text(
                        'Price: ₹${product.price.toStringAsFixed(2)} / ${product.unitLabel}'
                        '${product.type == 'pkt' && product.packetWeightGrams > 0 ? ' · ${product.packetWeightGrams.toStringAsFixed(0)} g' : ''}'
                        '${product.category == 'cake' && product.pieceWeightGrams > 0 ? ' · ${product.pieceWeightGrams.toStringAsFixed(0)} g/pc' : ''}',
                      ),
                      onTap: () {
                        Navigator.of(context).pop(product);
                      },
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
