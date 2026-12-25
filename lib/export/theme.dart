import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

/// Bundle the same typeface on Android and in the browser, including offline.
Future<pw.ThemeData> pdfTheme() async {
  final regular = await rootBundle.load('fonts/roboto-regular.ttf');
  final bold = await rootBundle.load('fonts/roboto-bold.ttf');
  return pw.ThemeData.withFont(
    base: pw.Font.ttf(regular),
    bold: pw.Font.ttf(bold),
  );
}
