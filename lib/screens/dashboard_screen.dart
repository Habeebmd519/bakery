import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../services/app_state.dart';
import '../widgets/metric_card.dart';
import '../widgets/section_title.dart';
import 'reports_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  Future<void> _pickDate(BuildContext context, AppState state) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: state.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) await state.changeDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return RefreshIndicator(
      onRefresh: state.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: const Color(0xFFB65D35),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(Icons.cake_rounded, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BAKERY LEDGER',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 1.6,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFB65D35),
                      ),
                    ),
                    Text(
                      'Good day, Manager',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: () => _pickDate(context, state),
                icon: const Icon(Icons.calendar_month_outlined),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF9D482A), Color(0xFFC8784D)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "TODAY'S OVERVIEW",
                  style: TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  state.prettyDate,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    _heroNumber(context, 'Produced', state.totalProduced),
                    _heroNumber(context, 'Issued', state.totalIssued),
                    _heroNumber(context, 'Wastage', state.totalWastage),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle(
            title: 'Daily snapshot',
            subtitle: 'A quick view of the selected day',
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.15,
            children: [
              MetricCard(
                label: 'Second shop quantity',
                value: state.secondIssued,
                icon: Icons.store_mall_directory_outlined,
                tint: const Color(0xFF7A69A6),
              ),
              MetricCard(
                label: 'Main shop balance',
                value: state.balance,
                icon: Icons.inventory_2_outlined,
                tint: const Color(0xFF52856C),
              ),
              MetricCard(
                label: 'Total wastage',
                value: state.totalWastage,
                icon: Icons.delete_outline_rounded,
                tint: const Color(0xFFC16A43),
              ),
              MetricCard(
                label: 'Products entered',
                value: state.entries.length,
                icon: Icons.list_alt_outlined,
                tint: const Color(0xFF527C9C),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const SectionTitle(
            title: 'Your daily ledgers',
            subtitle: 'One production and one issue ledger per day',
          ),
          const SizedBox(height: 12),
          _ledgerTile(
            context,
            'Production ledger',
            'Record all items baked today',
            Icons.bakery_dining_outlined,
            '${state.entries.where((e) => e.produced > 0).length} products entered',
            () {
              // Navigation is handled by the bottom bar; user can tap Production below.
            },
          ),
          const SizedBox(height: 10),
          _ledgerTile(
            context,
            'Issue ledger',
            'Salman snacks, Sharook bakery, returns and wastage',
            Icons.local_shipping_outlined,
            '${state.entries.where((e) => e.secondShopNet + e.wastage > 0).length} products entered',
            () {},
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 54,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ReportsScreen(fullPage: true),
                ),
              ),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: const Text('Generate & share PDF report'),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              'Main shop balance = Production − Second shop quantity − Wastage. It is not confirmed sales.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroNumber(BuildContext context, String label, num value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          NumberFormat('#,##0.###').format(value),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 25,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    ),
  );

  Widget _ledgerTile(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    String count,
    VoidCallback onTap,
  ) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDE7E0)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFF8EEE8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: const Color(0xFFB65D35)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  count,
                  style: const TextStyle(
                    color: Color(0xFFB65D35),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.black45),
        ],
      ),
    ),
  );
}
