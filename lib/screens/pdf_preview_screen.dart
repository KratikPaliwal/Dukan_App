import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'dart:typed_data';
import '../theme/app_theme.dart';

class PdfPreviewScreen extends StatelessWidget {
  final String title;
  final Future<Uint8List> Function() pdfBuilder;

  const PdfPreviewScreen({
    super.key,
    required this.title,
    required this.pdfBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBg,
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        backgroundColor: AppTheme.cardBg,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
        ),
        actions: [
          IconButton(
            onPressed: () async {
              final bytes = await pdfBuilder();
              await Printing.sharePdf(bytes: bytes, filename: '${title.replaceAll(' ', '_')}.pdf');
            },
            icon: const Icon(Icons.share_outlined, color: AppTheme.primary),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PdfPreview(
        build: (format) => pdfBuilder(),
        allowPrinting: true,
        allowSharing: true,
        canChangePageFormat: false,
        canChangeOrientation: false,
        canDebug: false,
        maxPageWidth: 700,
        loadingWidget: const Center(
          child: CircularProgressIndicator(
            color: AppTheme.primary,
          ),
        ),
        pdfFileName: '${title.replaceAll(' ', '_')}.pdf',
        actions: [
          PdfPreviewAction(
            icon: const Icon(Icons.print_rounded),
            onPressed: (context, build, format) async {
               final bytes = await build(format);
               await Printing.layoutPdf(onLayout: (_) => bytes);
            },
          ),
        ],
      ),
    );
  }
}
