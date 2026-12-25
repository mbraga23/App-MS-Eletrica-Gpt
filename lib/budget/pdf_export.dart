import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'models.dart';
import '../export/theme.dart';

/// Uses packaged fonts and generates the PDF on the device.
Future<Uint8List> buildQuotePdf(
  QuoteSnapshot quote, {
  PdfPageFormat format = PdfPageFormat.a4,
}) async {
  final doc = pw.Document(
    title: 'Orçamento - ${quote.project}',
    author: quote.company,
    creator: 'EletroDimensiona',
    subject: 'Orçamento de materiais e serviços',
  );
  final navy = PdfColor.fromHex('#102A49'), blue = PdfColor.fromHex('#1769E0');
  final gray = PdfColor.fromHex('#64748B'), pale = PdfColor.fromHex('#EFF4FA');
  final small = pw.TextStyle(fontSize: 8, color: gray);
  String date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  pw.Widget cell(String value, {bool header = false, bool right = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 8),
        child: pw.Text(
          value,
          textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
          style: pw.TextStyle(
            fontSize: header ? 8 : 9,
            color: header ? PdfColors.white : navy,
            fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      );
  pw.Widget columnsRow(
    List<pw.Widget> children, {
    required PdfColor background,
  }) => pw.Inseparable(
    child: pw.Container(
      decoration: pw.BoxDecoration(
        color: background,
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColor.fromHex('#DCE4EE'), width: .5),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(flex: 53, child: children[0]),
          pw.Expanded(flex: 11, child: children[1]),
          pw.Expanded(flex: 10, child: children[2]),
          pw.Expanded(flex: 18, child: children[3]),
          pw.Expanded(flex: 20, child: children[4]),
        ],
      ),
    ),
  );
  pw.Widget tableHeader() => columnsRow([
    cell('ITEM / DESCRIÇÃO', header: true),
    cell('QTD.', header: true, right: true),
    cell('UN.', header: true),
    cell('UNITÁRIO', header: true, right: true),
    cell('TOTAL', header: true, right: true),
  ], background: navy);
  pw.Widget materialRow(QuoteLine line, int index) => columnsRow([
    pw.Padding(
      padding: const pw.EdgeInsets.all(7),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            '${index + 1}. ${line.name}',
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: navy,
            ),
          ),
          if (line.note.isNotEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 4),
              child: pw.Text(line.note, style: small),
            ),
        ],
      ),
    ),
    cell(numberPt(line.quantity), right: true),
    cell(line.unit),
    cell(line.price == 0 ? 'A definir' : numberPt(line.price), right: true),
    cell(
      line.pending || line.price == 0 ? 'Revisar' : numberPt(line.total),
      right: true,
    ),
  ], background: index.isEven ? pale : PdfColors.white);
  pw.Widget pageHeader(pw.Context context) => pw.Container(
    margin: const pw.EdgeInsets.only(bottom: 16),
    padding: const pw.EdgeInsets.only(bottom: 10),
    decoration: pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: blue, width: 2)),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          'ELETRODIMENSIONA',
          style: pw.TextStyle(
            color: navy,
            fontWeight: pw.FontWeight.bold,
            fontSize: 12,
          ),
        ),
        pw.Text('ORÇAMENTO', style: pw.TextStyle(color: blue, fontSize: 10)),
      ],
    ),
  );
  pw.Widget pageFooter(pw.Context context) => pw.Container(
    padding: const pw.EdgeInsets.only(top: 10),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          'Emitido em ${date(quote.date)} - valores em reais',
          style: small,
        ),
        pw.Text('${context.pageNumber} / ${context.pagesCount}', style: small),
      ],
    ),
  );
  doc.addPage(
    pw.MultiPage(
      maxPages: 200,
      pageTheme: pw.PageTheme(
        pageFormat: format,
        margin: const pw.EdgeInsets.fromLTRB(32, 30, 32, 34),
        theme: await pdfTheme(),
      ),
      header: (context) => pw.Column(
        children: [
          pageHeader(context),
          if (context.pageNumber > 1) tableHeader(),
        ],
      ),
      footer: pageFooter,
      build: (context) => [
        pw.Text(
          quote.project,
          style: pw.TextStyle(
            fontSize: 22,
            color: navy,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'Responsável / empresa: ${quote.company.isEmpty ? 'Não informado' : quote.company}',
          style: pw.TextStyle(fontSize: 10),
        ),
        if (quote.contact.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 5),
            child: pw.Text(
              'Contato do responsável: ${quote.contact}',
              style: pw.TextStyle(fontSize: 10),
            ),
          ),
        pw.SizedBox(height: 6),
        pw.Text(
          'Validade: ${quote.validity}     |     Emissão: ${date(quote.date)}',
          style: small,
        ),
        pw.SizedBox(height: 14),
        pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(12),
          decoration: pw.BoxDecoration(
            color: pale,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'DADOS DO CLIENTE',
                style: pw.TextStyle(
                  color: navy,
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                'Nome: ${quote.client.isEmpty ? 'Não informado' : quote.client}',
                style: const pw.TextStyle(fontSize: 9),
              ),
              if (quote.clientDocument.isNotEmpty)
                pw.Text(
                  'CPF / CNPJ: ${quote.clientDocument}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              if (quote.clientPhone.isNotEmpty)
                pw.Text(
                  'Telefone / WhatsApp: ${quote.clientPhone}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              if (quote.clientEmail.isNotEmpty)
                pw.Text(
                  'E-mail: ${quote.clientEmail}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              if (quote.clientAddress.isNotEmpty)
                pw.Text(
                  'Endereço da obra: ${quote.clientAddress}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              if (quote.clientCity.isNotEmpty)
                pw.Text(
                  'Cidade / UF: ${quote.clientCity}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              if (quote.clientNotes.isNotEmpty) ...[
                pw.SizedBox(height: 3),
                pw.Text(
                  'Observações: ${quote.clientNotes}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ],
            ],
          ),
        ),
        pw.SizedBox(height: 18),
        tableHeader(),
        for (var i = 0; i < quote.lines.length; i++)
          materialRow(quote.lines[i], i),
        pw.SizedBox(height: 16),
        pw.Container(
          padding: const pw.EdgeInsets.all(15),
          decoration: pw.BoxDecoration(
            color: navy,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                quote.pending > 0 ? 'TOTAL PARCIAL' : 'TOTAL ESTIMADO',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                money(quote.total),
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 14),
        if (quote.pending > 0)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Text(
              'ATENÇÃO: ${quote.pending} item(ns) com quantidade, preço ou metragem pendente. '
              'Revisar pendências antes de fechar o orçamento.',
              style: pw.TextStyle(fontSize: 9, color: PdfColors.deepOrange800),
            ),
          ),
        pw.Text(
          quote.manualOnly
              ? 'A proposta inclui apenas os itens manuais descritos acima.'
              : 'Critério das fontes: ${quote.sumSources ? 'quantidades somadas' : 'maior quantidade dos componentes idênticos. Conferir itens sobrepostos'}. '
                    'Cabos internos do QDC são adicionais aos cabos dos circuitos. Edições manuais prevalecem.',
          style: small,
        ),
        pw.SizedBox(height: 12),
        pw.Text(
          'Condições e observações',
          style: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            color: navy,
            fontSize: 11,
          ),
        ),
        pw.SizedBox(height: 6),
        for (final paragraph in quote.notes.split('\n'))
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 5),
            child: pw.Text(paragraph, style: pw.TextStyle(fontSize: 9)),
          ),
        pw.SizedBox(height: 10),
        pw.Text(
          'Documento comercial estimativo. Não substitui projeto elétrico, levantamento de campo '
          'ou validação técnica da montagem. Marcas, modelos, perdas, frete e mão de obra devem ser confirmados.',
          style: small,
        ),
      ],
    ),
  );
  return doc.save();
}
