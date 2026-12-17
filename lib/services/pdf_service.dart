import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/ledger_entry.dart';
import '../models/product.dart';

class PdfService {
  Future<void> createAndShare({
    required List<LedgerEntry> entries,
    required List<Product> products,
    required String title,
    required String dateLabel,
  }) async {
    final pdf = pw.Document();

    // LOAD GOOGLE FONT: NOTO SANS
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );

    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
    );

    final pdfTheme = pw.ThemeData.withFont(base: regularFont, bold: boldFont);

    final productById = {
      for (final p in products)
        if (p.id != null) p.id!: p,
    };

    final numberFormat = NumberFormat('#,##0.##');

    final moneyFormat = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );

    double price(LedgerEntry e) => productById[e.productId]?.price ?? 0;

    String unit(LedgerEntry e) {
      final product = productById[e.productId];
      final type = (product?.type ?? 'pc').toLowerCase();
      if (type == 'kg') return 'kg';
      if (type == 'pkt') return 'pkt';
      if (product?.category == 'cake' && (product?.pieceWeightGrams ?? 0) > 0) {
        return 'pc (${product!.pieceWeightGrams.toStringAsFixed(0)} g)';
      }
      return 'pc';
    }

    String qty(num value, LedgerEntry e) =>
        '${numberFormat.format(value)} ${unit(e)}';

    final sorted = [...entries]
      ..sort(
        (a, b) =>
            a.productName.toLowerCase().compareTo(b.productName.toLowerCase()),
      );

    // PRODUCTION CALCULATIONS
    final productionValue = entries.fold<double>(
      0,
      (sum, e) => sum + (e.produced * price(e)),
    );

    final totalProduced = entries.fold<int>(0, (sum, e) => sum + e.produced);

    // SHAROOK CALCULATIONS
    final sharookNetValue = entries.fold<double>(
      0,
      (sum, e) => sum + (e.sharookNet * price(e)),
    );

    // SALMAN CALCULATIONS
    final salmanNetValue = entries.fold<double>(
      0,
      (sum, e) => sum + (e.salmanNet * price(e)),
    );

    final combinedIssueValue = sharookNetValue + salmanNetValue;

    final totalOpening = entries.fold<double>(
      0,
      (sum, e) => sum + e.openingStock,
    );

    final totalWastage = entries.fold<double>(0, (sum, e) => sum + e.wastage);

    final totalBalance = entries.fold<double>(0, (sum, e) => sum + e.balance);

    final sharookRows = sorted
        .where((e) => e.sharookIssued > 0 || e.sharookReturned > 0)
        .toList();

    final salmanRows = sorted
        .where((e) => e.salmanIssued > 0 || e.salmanReturned > 0)
        .toList();

    pdf.addPage(
      pw.MultiPage(
        theme: pdfTheme,
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // REPORT HEADER
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#9D482A'),
              borderRadius: pw.BorderRadius.circular(9),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'CALICUT BAKERY',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'DAILY PRODUCTION & ISSUE REPORT',
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 10,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  dateLabel,
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 20),

          // TABLE 1: PRODUCTION
          _heading('1. DAILY PRODUCTION'),

          _table(
            headers: [
              'Product',
              'Quantity produced',
              'Price / unit',
              'Total amount',
            ],
            rows: sorted
                .where((e) => e.produced > 0)
                .map(
                  (e) => [
                    e.productName,
                    qty(e.produced, e),
                    moneyFormat.format(price(e)),
                    moneyFormat.format(e.produced * price(e)),
                  ],
                )
                .toList(),
            emptyMessage: 'No production recorded.',
          ),

          pw.SizedBox(height: 8),

          _totalBox(
            'Total production value',
            moneyFormat.format(productionValue),
          ),

          pw.SizedBox(height: 20),

          // TABLE 2: SHAROOK
          _heading('2. ISSUED TO SHAROOK · BAKERY'),

          _table(
            headers: [
              'Product',
              'Sent',
              'Returned',
              'Net quantity',
              'Net amount',
            ],
            rows: sharookRows
                .map(
                  (e) => [
                    e.productName,
                    qty(e.sharookIssued, e),
                    qty(e.sharookReturned, e),
                    qty(e.sharookNet, e),
                    moneyFormat.format(e.sharookNet * price(e)),
                  ],
                )
                .toList(),
            emptyMessage: 'No Sharook entries recorded.',
          ),

          pw.SizedBox(height: 8),

          _totalBox(
            'Sharook total net issue value',
            moneyFormat.format(sharookNetValue),
          ),

          pw.SizedBox(height: 20),

          // TABLE 3: SALMAN
          _heading('3. ISSUED TO SALMAN · SNACKS'),

          _table(
            headers: [
              'Product',
              'Sent',
              'Returned',
              'Net quantity',
              'Net amount',
            ],
            rows: salmanRows
                .map(
                  (e) => [
                    e.productName,
                    qty(e.salmanIssued, e),
                    qty(e.salmanReturned, e),
                    qty(e.salmanNet, e),
                    moneyFormat.format(e.salmanNet * price(e)),
                  ],
                )
                .toList(),
            emptyMessage: 'No Salman entries recorded.',
          ),

          pw.SizedBox(height: 8),

          _totalBox(
            'Salman total net issue value',
            moneyFormat.format(salmanNetValue),
          ),

          pw.SizedBox(height: 20),

          // TABLE 4: TOTAL CALCULATION
          _heading('4. TOTAL CALCULATION'),

          _table(
            headers: ['Description', 'Amount'],
            rows: [
              ['Total production value', moneyFormat.format(productionValue)],
              ['Sharook net issue value', moneyFormat.format(sharookNetValue)],
              ['Salman net issue value', moneyFormat.format(salmanNetValue)],
              [
                'Combined net issue value',
                moneyFormat.format(combinedIssueValue),
              ],
            ],
            emptyMessage: 'No calculation data available.',
          ),

          pw.SizedBox(height: 16),

          // STOCK SUMMARY
          _heading('MAIN SHOP STOCK SUMMARY'),

          _table(
            headers: ['Description', 'Quantity'],
            rows: [
              ['Opening stock', numberFormat.format(totalOpening)],
              ['Total produced', numberFormat.format(totalProduced)],
              ['Total wastage', numberFormat.format(totalWastage)],
              ['Closing stock balance', numberFormat.format(totalBalance)],
            ],
            emptyMessage: 'No stock data available.',
          ),

          pw.SizedBox(height: 12),

          pw.Text(
            'Net quantity = Sent − Returned. '
            'Net amount = Net quantity × product selling price. '
            'Closing stock = Opening stock + Production − Salman net issued '
            '− Sharook net issued − Wastage.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),

          pw.SizedBox(height: 5),

          pw.Text(
            'Amounts are calculated using current product selling prices. '
            'They represent the value of quantities produced or issued, '
            'not confirmed sales revenue or money collected.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ],
      ),
    );

    final bytes = await pdf.save();
    final directory = await getTemporaryDirectory();

    final safeDate = dateLabel.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-');

    final file = File('${directory.path}/calicut-bakery-report-$safeDate.pdf');

    await file.writeAsBytes(bytes, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: title,
        text: 'Calicut Bakery report - $dateLabel',
      ),
    );
  }

  pw.Widget _heading(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Text(
        title,
        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  pw.Widget _table({
    required List<String> headers,
    required List<List<String>> rows,
    required String emptyMessage,
  }) {
    if (rows.isEmpty) {
      return pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Text(emptyMessage, style: const pw.TextStyle(fontSize: 9)),
      );
    }

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: rows,
      border: pw.TableBorder.all(color: PdfColors.grey300),
      headerDecoration: const pw.BoxDecoration(
        color: PdfColor.fromInt(0xFFF2E5DC),
      ),
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 7),
      cellStyle: const pw.TextStyle(fontSize: 7),
      cellAlignment: pw.Alignment.centerRight,
      headerAlignment: pw.Alignment.center,
      cellPadding: const pw.EdgeInsets.all(5),
    );
  }

  pw.Widget _totalBox(String label, String amount) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColor.fromHex('#F2E5DC'),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            amount,
            style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
