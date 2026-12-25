import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../budget/models.dart';
import 'model.dart';
import '../export/theme.dart';

Future<Uint8List> inspectionPdf(Inspection w, QuoteSnapshot q) async {
  final doc = pw.Document(title: 'Conferência de Wallbox', author: q.company);
  final navy = PdfColor.fromHex('#102A49'), blue = PdfColor.fromHex('#1769E0');
  final paper = PdfColor.fromHex('#EFF4FA');
  final style = pw.TextStyle(fontSize: 10, color: navy);
  final small = pw.TextStyle(fontSize: 9, color: navy, lineSpacing: 2);
  final strong = pw.TextStyle(
    fontSize: 10,
    fontWeight: pw.FontWeight.bold,
    color: navy,
  );
  final d = q.date;
  String clean(String t) =>
      t.replaceAll('Ω', 'ohm').replaceAll('•', '-').replaceAll('–', '-');
  pw.Widget title(String text) => pw.Padding(
    padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
    child: pw.Text(
      text,
      style: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        color: blue,
        fontSize: 13,
      ),
    ),
  );
  pw.Widget row(String key, String value, {bool filled = false}) =>
      pw.Container(
        color: filled ? paper : PdfColors.white,
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(flex: 4, child: pw.Text(clean(key), style: strong)),
            pw.Expanded(
              flex: 6,
              child: pw.Text(
                value.trim().isEmpty ? 'Pendente' : clean(value),
                style: style,
              ),
            ),
          ],
        ),
      );
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      theme: await pdfTheme(),
      margin: const pw.EdgeInsets.all(32),
      header: (ctx) => pw.Container(
        color: navy,
        padding: const pw.EdgeInsets.all(14),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'ELETRODIMENSIONA     /     WALLBOX',
              style: pw.TextStyle(
                color: PdfColors.white,
                fontWeight: pw.FontWeight.bold,
                fontSize: 14,
              ),
            ),
            pw.Text(
              '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.white),
            ),
          ],
        ),
      ),
      footer: (ctx) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Ficha preliminar de campo. Não autoriza energização.',
              style: small,
            ),
            pw.Text('${ctx.pageNumber} / ${ctx.pagesCount}', style: small),
          ],
        ),
      ),
      build: (ctx) => [
        title('Conferência de Wallbox  /  ${w.summary}'),
        pw.Text(warning, style: small),
        pw.SizedBox(height: 8),
        row('Empresa', q.company, filled: true),
        row('Responsável', w.technician),
        row('Cliente', q.client, filled: true),
        row(
          'Local',
          [
            q.clientAddress,
            q.clientCity,
          ].where((s) => s.isNotEmpty).join(' - '),
        ),
        row('Carregador', w.model, filled: true),
        if (w.vehicle.isNotEmpty) row('Veículo', w.vehicle),
        if (w.uc.isNotEmpty) row('Unidade consumidora', w.uc),
        if (w.protocol.isNotEmpty) row('Distribuidora / protocolo', w.protocol),
        row('Ligação', w.connection),
        row('Cabo e método', w.section, filled: true),
        row('Referência', w.reference),
        title('Resultados preliminares'),
        for (final e in w.readings.entries) row(e.key, e.value, filled: true),
        for (final alert in w.alerts)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 4),
            child: pw.Text(
              'ATENÇÃO - $alert',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.deepOrange800),
            ),
          ),
        if (w.missing.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 6),
            child: pw.Text(
              'Pendências: ${w.missing.join(', ')}.',
              style: small,
            ),
          ),
        title('Memória de cálculo'),
        pw.Text(assumptions, style: small),
        pw.SizedBox(height: 5),
        pw.Text(formulas, style: small),
        pw.NewPage(freeSpace: 320),
        title('Dados do circuito'),
        for (final k in Input.values)
          row(
            '${k.label} (${k.unit})',
            w.value(k) == null ? 'Pendente' : w.fields[k]!,
            filled: k.index.isEven,
          ),
        title('Vistoria  /  ${w.reviewed} de ${items.length} itens conferidos'),
        for (var i = 0; i < items.length; i++)
          row(w.checks[i].label, items[i], filled: i.isEven),
        title('Observações e medidas necessárias'),
        for (final p
            in (w.notes.trim().isEmpty ? 'Sem observações.' : w.notes).split(
              '\n',
            ))
          pw.Text(clean(p), style: style),
        pw.SizedBox(height: 12),
        pw.Text(
          'Referência de cálculo: Schneider Electric, Electrical Installation Guide, capítulos de recarga, proteção e queda de tensão. Conferir normas locais e manual do modelo.',
          style: small,
        ),
      ],
    ),
  );
  return doc.save();
}
