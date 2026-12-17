import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../services/app_state.dart';
import '../services/pdf_service.dart';
import '../widgets/section_title.dart';

class ReportsScreen extends StatefulWidget {
  final bool fullPage;
  const ReportsScreen({super.key, this.fullPage = false});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime? from;
  DateTime? to;
  bool generating = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final start = from ?? state.selectedDate;
    final end = to ?? state.selectedDate;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: widget.fullPage
          ? AppBar(
              title: const Text(
                'Reports',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null,
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, widget.fullPage ? 8 : 20, 20, 28),
        children: [
          if (!widget.fullPage)
            Text(
              'Reports',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
          if (!widget.fullPage) const SizedBox(height: 6),

          const SizedBox(height: 8),
          const SectionTitle(
            title: 'PDF report generator',
            subtitle: 'Choose a day or a custom date range',
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFEDE7E0)),
            ),
            child: Column(
              children: [
                _dateButton(
                  context,
                  'From date',
                  start,
                  (d) => setState(() => from = d),
                ),
                const SizedBox(height: 10),
                _dateButton(
                  context,
                  'To date',
                  end,
                  (d) => setState(() => to = d),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: generating
                        ? null
                        : () => _generate(context, state, start, end),
                    icon: generating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(
                      generating
                          ? 'Preparing report...'
                          : 'Generate & share PDF',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionTitle(
            title: 'Report includes',
            subtitle: 'Clear owner summary with separate manager tables',
          ),
          const SizedBox(height: 12),
          ...[
            ('Daily production summary', Icons.bakery_dining_outlined),
            (
              'Salman snacks and Sharook bakery issue / return breakdown',
              Icons.storefront_outlined,
            ),
            ('Item-wise wastage and balance', Icons.delete_outline),
            (
              'Wastage percentage and distribution analysis',
              Icons.analytics_outlined,
            ),
            ('Selected date range totals', Icons.date_range_outlined),
          ].map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFF2E5DC),
                child: Icon(item.$2, color: const Color(0xFF9D482A), size: 19),
              ),
              title: Text(
                item.$1,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4E6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Note: The app tracks production, distribution and wastage only. It does not calculate actual sales because there is no billing data.',
              style: TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
          const Align(
            alignment: Alignment.center,
            child: Text(
              'App version 0.0.4 by mdhabeeb.dev',
              style: TextStyle(
                fontSize: 11,
                color: Colors.black54,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateButton(
    BuildContext context,
    String label,
    DateTime date,
    ValueChanged<DateTime> onPick,
  ) => InkWell(
    onTap: () async {
      final d = await showDatePicker(
        context: context,
        initialDate: date,
        firstDate: DateTime(2020),
        lastDate: DateTime(2100),
      );
      if (d != null) onPick(d);
    },
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F5F0),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_month_outlined, color: Color(0xFF9D482A)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    letterSpacing: 1,
                    color: Colors.black54,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  DateFormat('d MMM yyyy').format(date),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right),
        ],
      ),
    ),
  );

  Future<void> _generate(
    BuildContext context,
    AppState state,
    DateTime start,
    DateTime end,
  ) async {
    if (end.isBefore(start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('To date must be on or after From date.')),
      );
      return;
    }
    setState(() => generating = true);
    try {
      final entries = await state.entriesForRange(start, end);
      if (!mounted) return;
      if (entries.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No ledger data found for this date range.'),
          ),
        );
      } else {
        final label = start == end
            ? DateFormat('d MMM yyyy').format(start)
            : '${DateFormat('d MMM yyyy').format(start)} to ${DateFormat('d MMM yyyy').format(end)}';
        await PdfService().createAndShare(
          entries: entries,
          products: state.products,
          title: 'Bakery ledger report',
          dateLabel: label,
        );
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not generate PDF: $e')));
    } finally {
      if (mounted) setState(() => generating = false);
    }
  }
}
