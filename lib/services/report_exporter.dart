import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/search_hit.dart';

enum ReportFormat { csv, txt, pdf }

class ReportExporter {
  Future<void> export({
    required List<SearchHit> hits,
    required String outputPath,
    required ReportFormat format,
    String? query,
  }) async {
    switch (format) {
      case ReportFormat.csv:
        await File(outputPath).writeAsString(_toCsv(hits));
      case ReportFormat.txt:
        await File(outputPath).writeAsString(_toTxt(hits, query));
      case ReportFormat.pdf:
        final doc = await _toPdf(hits, query);
        await File(outputPath).writeAsBytes(await doc.save());
    }
  }

  String _toCsv(List<SearchHit> hits) {
    final buf = StringBuffer('path,extension,match_count\n');
    for (final h in hits) {
      buf.writeln(
        '"${h.path.replaceAll('"', '""')}",${h.extension},${h.matchCount}',
      );
    }
    return buf.toString();
  }

  String _toTxt(List<SearchHit> hits, String? query) {
    final buf = StringBuffer();
    buf.writeln('Multi-File Search Report');
    if (query != null && query.isNotEmpty) {
      buf.writeln('Query: $query');
    }
    buf.writeln('Files with matches: ${hits.length}');
    buf.writeln('');
    for (final h in hits) {
      buf.writeln(h.path);
      buf.writeln('  Extension: ${h.extension}');
      buf.writeln('  Matches: ${h.matchCount}');
      for (final s in h.snippets) {
        buf.writeln('  - $s');
      }
      buf.writeln('');
    }
    return buf.toString();
  }

  Future<pw.Document> _toPdf(List<SearchHit> hits, String? query) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'Multi-File Search Report',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          if (query != null && query.isNotEmpty)
            pw.Text('Query: $query', style: const pw.TextStyle(fontSize: 12)),
          pw.SizedBox(height: 8),
          pw.Text('Files with matches: ${hits.length}'),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const ['Path', 'Ext', 'Count'],
            data: [
              for (final h in hits)
                [h.path, h.extension, h.matchCount.toString()],
            ],
            cellStyle: const pw.TextStyle(fontSize: 8),
            headerStyle: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
    return doc;
  }
}
