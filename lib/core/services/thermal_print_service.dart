import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class ThermalPrintService {
  Future<void> printReceipt(
    Uint8List pdfBytes, {
    PdfPageFormat? format,
  }) async {
    await Printing.layoutPdf(
      onLayout: (_) => pdfBytes,
      format: format ?? PdfPageFormat.roll80,
    );
  }
}
