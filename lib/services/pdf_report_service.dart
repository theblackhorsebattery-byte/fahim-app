import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/assessment_session.dart';
import '../models/question.dart';

/// Generates crisp Arabic RTL PDF reports using the bundled Tajawal TTF fonts.
class PdfReportService {
  static Future<Uint8List> buildSessionPdf(AssessmentSession session) async {
    final regularFontData =
        await rootBundle.load('assets/fonts/Tajawal-Regular.ttf');
    final boldFontData = await rootBundle.load('assets/fonts/Tajawal-Bold.ttf');
    final regularFont = pw.Font.ttf(regularFontData);
    final boldFont = pw.Font.ttf(boldFontData);

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(
        base: regularFont,
        bold: boldFont,
      ),
    );

    final dateStr = DateFormat('yyyy/MM/dd - HH:mm').format(session.completedAt);
    final scoreColor = _scorePdfColor(session.overallScore);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        textDirection: pw.TextDirection.rtl,
        build: (context) => [
          // Header banner
          pw.Container(
            padding: const pw.EdgeInsets.all(18),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF0F766E),
              borderRadius: pw.BorderRadius.circular(12),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'تقرير التقييم الدلالي — فَهيم',
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 18,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'البنك: ${session.bankTitle}',
                      style: pw.TextStyle(
                        font: regularFont,
                        fontSize: 12,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.Text(
                      'الطالب: ${session.studentName}   |   التاريخ: $dateStr',
                      style: pw.TextStyle(
                        font: regularFont,
                        fontSize: 10,
                        color: PdfColor.fromInt(0xFFD1FAE5),
                      ),
                    ),
                  ],
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        '${session.overallScore.round()}%',
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 22,
                          color: scoreColor,
                        ),
                      ),
                      pw.Text(
                        session.overallLevel.shortLabel,
                        style: pw.TextStyle(
                          font: boldFont,
                          fontSize: 9,
                          color: scoreColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // Summary stat cards
          pw.Row(
            children: [
              _statBox(
                label: 'متقن (85-100%)',
                value: '${session.masteredCount}',
                color: PdfColor.fromInt(0xFF10B981),
                boldFont: boldFont,
                regularFont: regularFont,
              ),
              pw.SizedBox(width: 8),
              _statBox(
                label: 'فهم جزئي (50-84%)',
                value: '${session.partialCount}',
                color: PdfColor.fromInt(0xFFF59E0B),
                boldFont: boldFont,
                regularFont: regularFont,
              ),
              pw.SizedBox(width: 8),
              _statBox(
                label: 'مراجعة عاجلة (<50%)',
                value: '${session.urgentCount}',
                color: PdfColor.fromInt(0xFFEF4444),
                boldFont: boldFont,
                regularFont: regularFont,
              ),
              pw.SizedBox(width: 8),
              _statBox(
                label: 'وقت الجلسة',
                value: session.formattedDuration,
                color: PdfColor.fromInt(0xFF4338CA),
                boldFont: boldFont,
                regularFont: regularFont,
              ),
            ],
          ),
          pw.SizedBox(height: 18),

          // Weak units recommendations
          if (session.weakUnits.isNotEmpty) ...[
            pw.Text(
              'الموضوعات التي تحتاج إلى مراجعة:',
              style: pw.TextStyle(font: boldFont, fontSize: 13),
            ),
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromInt(0xFFFFFBEB),
                border: pw.Border.all(color: PdfColor.fromInt(0xFFFCD34D)),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: session.weakUnits
                    .map(
                      (e) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 2),
                        child: pw.Text(
                          '• ${e.key}: ${e.value.round()}% (${MasteryLevel.fromScore(e.value).arabicLabel})',
                          style: pw.TextStyle(font: regularFont, fontSize: 11),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            pw.SizedBox(height: 16),
          ],

          // Detailed attempts
          if (session.attempts.isNotEmpty) ...[
            pw.Text(
              'تفاصيل تقييم كل سؤال:',
              style: pw.TextStyle(font: boldFont, fontSize: 13),
            ),
            pw.SizedBox(height: 8),
            ...session.attempts.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final att = entry.value;
              final col = _scorePdfColor(att.evaluation.score);
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColor.fromInt(0xFFE2E8F0)),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            '$idx. ${att.questionText}',
                            style: pw.TextStyle(font: boldFont, fontSize: 11),
                          ),
                        ),
                        pw.SizedBox(width: 8),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: pw.BoxDecoration(
                            color: col,
                            borderRadius: pw.BorderRadius.circular(6),
                          ),
                          child: pw.Text(
                            '${att.evaluation.score.round()}%',
                            style: pw.TextStyle(
                              font: boldFont,
                              fontSize: 10,
                              color: PdfColors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      'إجابة الطالب: ${att.studentAnswer}',
                      style: pw.TextStyle(font: regularFont, fontSize: 10),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'الإجابة النموذجية: ${att.modelAnswer}',
                      style: pw.TextStyle(
                        font: regularFont,
                        fontSize: 10,
                        color: PdfColor.fromInt(0xFF0F766E),
                      ),
                    ),
                    if (att.evaluation.missingPoints.isNotEmpty) ...[
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'النقاط المفقودة: ${att.evaluation.missingPoints.join('، ')}',
                        style: pw.TextStyle(
                          font: regularFont,
                          fontSize: 9.5,
                          color: PdfColor.fromInt(0xFFDC2626),
                        ),
                      ),
                    ],
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'التغذية الراجعة: ${att.evaluation.feedback}',
                      style: pw.TextStyle(
                        font: boldFont,
                        fontSize: 9.5,
                        color: PdfColor.fromInt(0xFF334155),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static Future<void> shareOrPrintSessionPdf(AssessmentSession session) async {
    final bytes = await buildSessionPdf(session);
    final safeName = 'fahim_report_${session.completedAt.millisecondsSinceEpoch}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: safeName);
  }

  static pw.Widget _statBox({
    required String label,
    required String value,
    required PdfColor color,
    required pw.Font boldFont,
    required pw.Font regularFont,
  }) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: color, width: 1.1),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          children: [
            pw.Text(
              value,
              style: pw.TextStyle(font: boldFont, fontSize: 14, color: color),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              label,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(font: regularFont, fontSize: 8.5),
            ),
          ],
        ),
      ),
    );
  }

  static PdfColor _scorePdfColor(double score) {
    if (score >= 85) return PdfColor.fromInt(0xFF10B981);
    if (score >= 50) return PdfColor.fromInt(0xFFF59E0B);
    return PdfColor.fromInt(0xFFEF4444);
  }
}
