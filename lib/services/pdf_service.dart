import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:typed_data';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import '../models/customer.dart';
import '../models/milk_entry.dart';

class PdfService {
  // Format phone: 1234567890 → +91 12345 67890
  String _formatPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) {
      return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
    }
    if (digits.length == 12 && digits.startsWith('91')) {
      return '+${digits.substring(0, 2)} ${digits.substring(2, 7)} ${digits.substring(7)}';
    }
    return phone;
  }

  pw.Widget _row(String label, String value, {
    pw.Font? labelFont,
    pw.Font? valueFont,
    double fontSize = 13,
    pw.FontWeight labelWeight = pw.FontWeight.normal,
    pw.FontWeight valueWeight = pw.FontWeight.bold,
    PdfColor labelColor = PdfColors.black,
    PdfColor valueColor = PdfColors.black,
  }) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(font: labelFont, fontSize: fontSize, fontWeight: labelWeight, color: labelColor)),
        pw.Text(value, style: pw.TextStyle(font: valueFont, fontSize: fontSize, fontWeight: valueWeight, color: valueColor)),
      ],
    );
  }

  Future<Uint8List> generateMonthlyBill({
    required Customer customer,
    required List<MilkEntry> monthEntries,
    required double previousBalance,
    required String monthLabel,
    required Map<String, String> translations,
    bool isHindi = false, 
    List<Map<String, dynamic>> historicalBreakdown = const [],
  }) async {
    final pdf = pw.Document();
    final regular = pw.Font.helvetica();
    final bold    = pw.Font.helveticaBold();

    double monthTotal  = monthEntries.fold(0, (s, e) => s + e.quantity * e.pricePerLiter);
    double breakdownTotal = historicalBreakdown.fold(0.0, (s, item) => s + (item['total'] as double));
    double grandTotal  = previousBalance + (historicalBreakdown.isEmpty ? monthTotal : breakdownTotal);
    String capitalizedName = customer.name
        .split(' ')
        .map((s) => s.isNotEmpty ? '${s[0].toUpperCase()}${s.substring(1).toLowerCase()}' : '')
        .join(' ');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 48, vertical: 48),
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Paliwal Doodh Dairy', style: pw.TextStyle(font: bold, fontSize: 28)),
                    pw.SizedBox(height: 4),
                    pw.Text('MONTHLY MILK BILL', style: pw.TextStyle(font: bold, fontSize: 11, color: PdfColors.grey700, letterSpacing: 1.2)),
                    pw.SizedBox(height: 2),
                    pw.Text(monthLabel, style: pw.TextStyle(font: regular, fontSize: 11, color: PdfColors.grey600)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(capitalizedName, style: pw.TextStyle(font: bold, fontSize: 15)),
                    pw.SizedBox(height: 3),
                    pw.Text(_formatPhone(customer.phone), style: pw.TextStyle(font: regular, fontSize: 11, color: PdfColors.grey700)),
                    pw.SizedBox(height: 3),
                    pw.Text('Rate: Rs. ${customer.pricePerLiter.toStringAsFixed(2)} / Liter', style: pw.TextStyle(font: bold, fontSize: 11)),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Divider(thickness: 1.5, color: PdfColors.black),
            pw.SizedBox(height: 28),

            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
              columnWidths: {
                0: const pw.FlexColumnWidth(3),
                1: const pw.FlexColumnWidth(2),
                2: const pw.FlexColumnWidth(2),
              },
              children: [
                // Table Header
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Description / Month', style: pw.TextStyle(font: bold, fontSize: 10))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Quantity', style: pw.TextStyle(font: bold, fontSize: 10))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Amount (Rs.)', style: pw.TextStyle(font: bold, fontSize: 10))),
                  ],
                ),
                
                // 1. Initial Starting Balance (The 'previousBalance' set in the customer profile)
                if (previousBalance != 0)
                  pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Starting Balance / Initial Debt', style: pw.TextStyle(font: regular, fontSize: 10))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('-', style: pw.TextStyle(font: regular, fontSize: 10), textAlign: pw.TextAlign.center)),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Rs. ${previousBalance.toStringAsFixed(2)}', style: pw.TextStyle(font: regular, fontSize: 10))),
                    ],
                  ),
                
                // 2. Individual Unpaid Months
                ...historicalBreakdown.map((item) {
                  return pw.TableRow(
                    children: [
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Bill for ${item['month']}', style: pw.TextStyle(font: regular, fontSize: 10))),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('${(item['qty'] as double).toStringAsFixed(2)} L', style: pw.TextStyle(font: regular, fontSize: 10), textAlign: pw.TextAlign.center)),
                      pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Rs. ${(item['total'] as double).toStringAsFixed(2)}', style: pw.TextStyle(font: regular, fontSize: 10))),
                    ],
                  );
                }),

                // 4. Grand Total Row
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('GRAND TOTAL OUTSTANDING', style: pw.TextStyle(font: bold, fontSize: 12))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('', style: pw.TextStyle(font: bold, fontSize: 12))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Rs. ${grandTotal.toStringAsFixed(2)}', style: pw.TextStyle(font: bold, fontSize: 12, color: PdfColors.blue900))),
                  ],
                ),
              ],
            ),

            pw.Spacer(),
            
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Statement generated on ${DateFormat('dd MMM yyyy').format(DateTime.now())}', style: pw.TextStyle(font: regular, fontSize: 8, color: PdfColors.grey600)),
                    pw.SizedBox(height: 2),
                    pw.Text('Thank you for your business!', style: pw.TextStyle(font: regular, fontSize: 10, color: PdfColors.grey600)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.SizedBox(width: 160, child: pw.Divider(thickness: 1, color: PdfColors.black)),
                    pw.SizedBox(height: 4),
                    pw.Text('Authorized Signature', style: pw.TextStyle(font: regular, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  Future<Uint8List> generateCombinedBill({
    required String familyName,
    required String familyPhone,
    required List<Map<String, dynamic>> memberData, 
    required String monthLabel,
    required Map<String, String> translations,
  }) async {
    final pdf = pw.Document();
    final regular = pw.Font.helvetica();
    final bold = pw.Font.helveticaBold();

    double totalOutstanding = 0;
    double totalMonthAmount = 0;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 48, vertical: 48),
        build: (pw.Context ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Paliwal Doodh Dairy', style: pw.TextStyle(font: bold, fontSize: 26)),
                    pw.Text('COMBINED MONTHLY BILL', style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.grey700)),
                    pw.Text(monthLabel, style: pw.TextStyle(font: regular, fontSize: 11, color: PdfColors.grey600)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(familyName.toUpperCase(), style: pw.TextStyle(font: bold, fontSize: 16)),
                    pw.Text(_formatPhone(familyPhone), style: pw.TextStyle(font: regular, fontSize: 11)),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Divider(thickness: 2),
            pw.SizedBox(height: 20),

            ...memberData.map((data) {
              final Customer c = data['customer'];
              final List<MilkEntry> entries = data['entries'];
              final double prevBal = data['prevBal'];
              
              double monthSum = entries.fold(0.0, (s, e) => s + e.quantity * e.pricePerLiter);
              double totalLiters = entries.fold(0.0, (s, e) => s + e.quantity);
              
              totalOutstanding += prevBal;
              totalMonthAmount += monthSum;

              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 24),
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300), borderRadius: pw.BorderRadius.circular(8)),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(c.name, style: pw.TextStyle(font: bold, fontSize: 14)),
                    pw.SizedBox(height: 8),
                    _row('Quantity', '${totalLiters % 1 == 0 ? totalLiters.toInt() : totalLiters.toStringAsFixed(2).replaceAll(RegExp(r"0+$"), "").replaceAll(RegExp(r"\.$"), "")} L', fontSize: 11),
                    _row('Rate', 'Rs. ${c.pricePerLiter.toStringAsFixed(2)}', fontSize: 11),
                    _row('Monthly Total', 'Rs. ${monthSum.toStringAsFixed(2)}', fontSize: 11),
                    pw.Divider(height: 12, color: PdfColors.grey200),
                    _row('Previous Outstanding', 'Rs. ${prevBal.toStringAsFixed(2)}', fontSize: 11),
                  ],
                ),
              );
            }),

            pw.Spacer(),
            
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(color: PdfColors.grey100, borderRadius: pw.BorderRadius.circular(8)),
              child: pw.Column(
                children: [
                  _row('Combined Monthly Total', 'Rs. ${totalMonthAmount.toStringAsFixed(2)}', fontSize: 13, valueWeight: pw.FontWeight.bold),
                  pw.SizedBox(height: 8),
                  _row('Combined Previous Outstanding', 'Rs. ${totalOutstanding.toStringAsFixed(2)}', fontSize: 13, valueWeight: pw.FontWeight.bold),
                  pw.Divider(height: 20, thickness: 1.5, color: PdfColors.black),
                  _row('TOTAL CONSOLIDATED DUE', 'Rs. ${(totalMonthAmount + totalOutstanding).toStringAsFixed(2)}', fontSize: 16, valueWeight: pw.FontWeight.bold),
                ],
              ),
            ),
            
            pw.SizedBox(height: 40),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Combined statement generated for all accounts under this phone number.', style: pw.TextStyle(font: regular, fontSize: 8, color: PdfColors.grey600)),
                pw.Column(
                  children: [
                    pw.SizedBox(width: 120, child: pw.Divider(thickness: 1)),
                    pw.Text('Authorized Seal', style: pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return pdf.save();
  }

  Future<Uint8List> generateMasterOutstandingReport({
    required List<Map<String, dynamic>> customerBalances,
    required String monthLabel,
  }) async {
    final pdf = pw.Document();
    
    // Fallback to default fonts
    final regular = pw.Font.helvetica();
    final bold = pw.Font.helveticaBold();

    double totalOutstanding = customerBalances.fold(0.0, (s, item) => s + (item['amount'] as double));

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // Header
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('PALIWAL DOODH DAIRY', style: pw.TextStyle(font: bold, fontSize: 24, color: PdfColors.blue800)),
                    pw.SizedBox(height: 4),
                    pw.Text('Master Outstanding Report', style: pw.TextStyle(font: regular, fontSize: 14)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(monthLabel, style: pw.TextStyle(font: bold, fontSize: 14)),
                    pw.Text('Date: ${DateFormat('dd MMM yyyy').format(DateTime.now())}', style: pw.TextStyle(font: regular, fontSize: 10)),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Total Summary
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.orange50,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL OUTSTANDING BALANCE', style: pw.TextStyle(font: bold, fontSize: 14, color: PdfColors.orange900)),
                pw.Text('Rs. ${totalOutstanding.toStringAsFixed(2)}', style: pw.TextStyle(font: bold, fontSize: 16, color: PdfColors.orange900)),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Table
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300),
            columnWidths: {
              0: const pw.FlexColumnWidth(3),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(1.5),
            },
            children: [
              // Header Row
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Customer Name', style: pw.TextStyle(font: bold, fontSize: 11))),
                  pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Phone Number', style: pw.TextStyle(font: bold, fontSize: 11))),
                  pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Amount Due', style: pw.TextStyle(font: bold, fontSize: 11), textAlign: pw.TextAlign.right)),
                ],
              ),
              // Data Rows
              ...customerBalances.map((item) {
                return pw.TableRow(
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(item['name'] as String, style: pw.TextStyle(font: regular, fontSize: 10))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text(_formatPhone(item['phone'] as String), style: pw.TextStyle(font: regular, fontSize: 10))),
                    pw.Padding(padding: const pw.EdgeInsets.all(8), child: pw.Text('Rs. ${(item['amount'] as double).toStringAsFixed(2)}', style: pw.TextStyle(font: bold, fontSize: 10, color: PdfColors.red800), textAlign: pw.TextAlign.right)),
                  ],
                );
              }),
            ],
          ),
          
          pw.SizedBox(height: 30),
          pw.Center(child: pw.Text('-- End of Report --', style: pw.TextStyle(font: regular, fontSize: 10, color: PdfColors.grey600))),
        ],
      ),
    );

    return pdf.save();
  }

  Future<void> sharePdf(Uint8List bytes, String filename) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$filename');
    await file.writeAsBytes(bytes);
    
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Milk Bill from Paliwal Doodh Dairy',
    );
  }

  Future<void> shareToWhatsApp(Uint8List bytes, String filename, String phone) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$filename');
    await file.writeAsBytes(bytes);

    String cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    if (cleanPhone.length == 10) {
      cleanPhone = '91$cleanPhone'; 
    }

    // Try opening WhatsApp directly with the contact
    final whatsappUri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent("Milk Bill from Paliwal Doodh Dairy")}');
    
    try {
      if (await canLaunchUrl(whatsappUri)) {
        await launchUrl(whatsappUri, mode: LaunchMode.externalApplication);
        // Give WhatsApp time to open before sharing the file
        await Future.delayed(const Duration(milliseconds: 800));
      }
    } catch (_) {}
    
    // Share the PDF file via the system share sheet (works with WhatsApp and others)
    await Share.shareXFiles(
      [XFile(file.path)],
      text: 'Milk Bill from Paliwal Doodh Dairy',
      subject: filename,
    );
  }
}
