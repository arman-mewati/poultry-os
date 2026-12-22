import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

class FarmReportSummary {
  final String farmName;
  final String dateRangeLabel;
  final String currencySymbol;
  final int totalPlaced;
  final int currentLive;
  final int totalMortality;
  final double mortalityRatePct;
  final double totalFeedKg;
  final double avgWeightKg;
  final double estimatedBiomassKg;
  final double? fcr;
  final double totalExpenses;
  final double totalIncome;
  final double netProfitLoss;
  final Map<String, double> expenseBreakdown;
  final List<List<String>> flockRows;

  const FarmReportSummary({
    required this.farmName,
    required this.dateRangeLabel,
    required this.currencySymbol,
    required this.totalPlaced,
    required this.currentLive,
    required this.totalMortality,
    required this.mortalityRatePct,
    required this.totalFeedKg,
    required this.avgWeightKg,
    required this.estimatedBiomassKg,
    required this.fcr,
    required this.totalExpenses,
    required this.totalIncome,
    required this.netProfitLoss,
    required this.expenseBreakdown,
    required this.flockRows,
  });
}

class ExportService {
  ExportService._();

  static Future<Uint8List> buildReportPdf(FarmReportSummary summary) async {
    final doc = pw.Document();
    final fmt = NumberFormat('#,##0.##');
    final generatedAt = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now());

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'PoultryOS Farm Report',
                    style: pw.TextStyle(
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#232A4B'),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    '${summary.farmName}  |  ${summary.dateRangeLabel}',
                    style: pw.TextStyle(
                      fontSize: 11,
                      color: PdfColor.fromHex('#89909E'),
                    ),
                  ),
                ],
              ),
              pw.Text(
                'Generated: $generatedAt',
                style: pw.TextStyle(
                  fontSize: 10,
                  color: PdfColor.fromHex('#89909E'),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Divider(color: PdfColor.fromHex('#E9ECF0')),
          pw.SizedBox(height: 12),
          pw.Text(
            'Performance Summary',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#232A4B'),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Metric', 'Value', 'Metric', 'Value'],
            data: [
              [
                'Birds Placed',
                '${summary.totalPlaced}',
                'Live Birds',
                '${summary.currentLive}',
              ],
              [
                'Cumulative Mortality',
                '${summary.totalMortality} (${summary.mortalityRatePct.toStringAsFixed(2)}%)',
                'Total Feed Consumed',
                '${fmt.format(summary.totalFeedKg)} kg',
              ],
              [
                'Avg Bird Weight',
                '${summary.avgWeightKg.toStringAsFixed(3)} kg',
                'Live Biomass',
                '${fmt.format(summary.estimatedBiomassKg)} kg',
              ],
              [
                'FCR',
                summary.fcr != null ? summary.fcr!.toStringAsFixed(2) : 'N/A',
                'Net Profit / Loss',
                '${summary.currencySymbol}${fmt.format(summary.netProfitLoss)}',
              ],
            ],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 10,
            ),
            headerDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#232A4B'),
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellPadding: const pw.EdgeInsets.all(6),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Financial Breakdown',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#232A4B'),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: ['Category', 'Amount (${summary.currencySymbol})'],
            data: [
              ...summary.expenseBreakdown.entries.map(
                (e) => [e.key, '${summary.currencySymbol}${fmt.format(e.value)}'],
              ),
              ['Total Expenses', '${summary.currencySymbol}${fmt.format(summary.totalExpenses)}'],
              ['Total Sales Income', '${summary.currencySymbol}${fmt.format(summary.totalIncome)}'],
              ['Estimated Net P/L', '${summary.currencySymbol}${fmt.format(summary.netProfitLoss)}'],
            ],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
              fontSize: 10,
            ),
            headerDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#F27424'),
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellPadding: const pw.EdgeInsets.all(6),
          ),
          if (summary.flockRows.isNotEmpty) ...[
            pw.SizedBox(height: 16),
            pw.Text(
              'Flock Details',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#232A4B'),
              ),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: ['Batch', 'Breed', 'Status', 'Placed', 'Live', 'Mortality'],
              data: summary.flockRows,
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 10,
              ),
              headerDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#232A4B'),
              ),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellPadding: const pw.EdgeInsets.all(5),
            ),
          ],
        ],
      ),
    );
    return doc.save();
  }

  static String buildReportCsv(FarmReportSummary summary) {
    final rows = <List<dynamic>>[
      ['PoultryOS Farm Report'],
      ['Farm Name', summary.farmName],
      ['Period', summary.dateRangeLabel],
      [],
      ['Metric', 'Value'],
      ['Total Birds Placed', summary.totalPlaced],
      ['Current Live Birds', summary.currentLive],
      ['Cumulative Mortality', summary.totalMortality],
      ['Mortality Rate (%)', summary.mortalityRatePct.toStringAsFixed(2)],
      ['Total Feed Consumed (kg)', summary.totalFeedKg.toStringAsFixed(2)],
      ['Average Bird Weight (kg)', summary.avgWeightKg.toStringAsFixed(3)],
      ['Estimated Live Biomass (kg)', summary.estimatedBiomassKg.toStringAsFixed(2)],
      ['FCR', summary.fcr != null ? summary.fcr!.toStringAsFixed(2) : 'N/A'],
      ['Total Expenses', summary.totalExpenses.toStringAsFixed(2)],
      ['Total Income', summary.totalIncome.toStringAsFixed(2)],
      ['Estimated Profit/Loss', summary.netProfitLoss.toStringAsFixed(2)],
      [],
      ['Batch', 'Breed', 'Status', 'Placed', 'Live', 'Mortality'],
      ...summary.flockRows,
    ];
    return const CsvEncoder().convert(rows);
  }

  static Future<void> printOrPreviewPdf(FarmReportSummary summary) async {
    final bytes = await buildReportPdf(summary);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }

  static Future<File> saveCsvFile(FarmReportSummary summary) async {
    final dir = await getApplicationDocumentsDirectory();
    final ts = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File('${dir.path}/poultry_os_report_$ts.csv');
    await file.writeAsString(buildReportCsv(summary));
    return file;
  }

  static Future<File> savePdfFile(FarmReportSummary summary) async {
    final dir = await getApplicationDocumentsDirectory();
    final ts = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File('${dir.path}/poultry_os_report_$ts.pdf');
    final bytes = await buildReportPdf(summary);
    await file.writeAsBytes(bytes);
    return file;
  }

  static Future<void> shareFile(File file, {String? subject}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: subject ?? 'PoultryOS Farm Report',
      ),
    );
  }
}
