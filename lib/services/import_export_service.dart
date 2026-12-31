import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:uuid/uuid.dart';
import '../models/assessment_session.dart';
import '../models/question.dart';
import '../models/question_bank.dart';
import 'arabic_nlp_engine.dart';
import 'gemini_ai_service.dart';

class ImportExportService {
  static const _uuid = Uuid();
  static const String bankPrefix = 'FAHIM-BANK:';
  static const String resultPrefix = 'FAHIM-RES:';

  /// Encode a QuestionBank + its Questions into a portable share string (offline!)
  static String encodeBankForShare(
      QuestionBank bank, List<Question> questions) {
    final payload = {
      'v': 1,
      'title': bank.title,
      'subject': bank.subject,
      'desc': bank.description,
      'teacher': bank.teacherName,
      'code': bank.shareCode,
      'color': bank.colorValue,
      'qs': questions.map((q) => q.toShareJson()).toList(),
    };
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final compressed = gzip.encode(jsonBytes);
    return '$bankPrefix${base64UrlEncode(compressed)}';
  }

  /// Decode a shared bank code (FAHIM-BANK:...) OR plain JSON object
  static ({QuestionBank bank, List<Question> questions})? decodeSharedBank(
      String rawInput) {
    try {
      var trimmed = rawInput.trim();
      Map<String, dynamic> map;
      if (trimmed.startsWith(bankPrefix)) {
        final b64 = trimmed.substring(bankPrefix.length).trim();
        final compressed = base64Url.decode(b64);
        final jsonBytes = gzip.decode(compressed);
        map = jsonDecode(utf8.decode(jsonBytes)) as Map<String, dynamic>;
      } else {
        map = jsonDecode(trimmed) as Map<String, dynamic>;
      }

      final bankId = _uuid.v4();
      final bank = QuestionBank(
        id: bankId,
        title: (map['title'] as String?)?.trim().isNotEmpty == true
            ? (map['title'] as String).trim()
            : 'بنك أسئلة مشترك',
        subject: (map['subject'] as String?)?.trim().isNotEmpty == true
            ? (map['subject'] as String).trim()
            : 'عام',
        description: map['desc'] as String? ?? map['description'] as String? ?? '',
        teacherName:
            map['teacher'] as String? ?? map['teacherName'] as String? ?? 'معلم',
        shareCode: map['code'] as String? ??
            map['shareCode'] as String? ??
            generateShortCode(map['subject'] as String? ?? 'GEN'),
        isTeacherBank: true,
        colorValue: map['color'] as int? ?? 0xFF0F766E,
        createdAt: DateTime.now(),
      );

      final rawQs = (map['qs'] ?? map['questions']) as List<dynamic>? ?? [];
      final qs = <Question>[];
      for (final item in rawQs) {
        if (item is Map<String, dynamic>) {
          final text = (item['t'] ?? item['text'] ?? '').toString().trim();
          final ans =
              (item['a'] ?? item['modelAnswer'] ?? '').toString().trim();
          if (text.isEmpty || ans.isEmpty) continue;
          final rawKeys = item['k'] ?? item['keyElements'];
          final keys = rawKeys is List
              ? rawKeys.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
              : ArabicNlpEngine.extractKeyElements(ans);
          qs.add(Question(
            id: _uuid.v4(),
            bankId: bankId,
            text: text,
            modelAnswer: ans,
            keyElements: keys,
            difficulty:
                Difficulty.fromString((item['d'] ?? item['difficulty'])?.toString()),
            unitTag: (item['u'] ?? item['unitTag'] ?? 'عام').toString().trim(),
            simplifiedExplanation:
                (item['e'] ?? item['simplifiedExplanation'])?.toString(),
          ));
        }
      }
      if (qs.isEmpty) return null;
      return (bank: bank, questions: qs);
    } catch (_) {
      return null;
    }
  }

  /// Encode a student session report so the student can send it to their teacher
  static String encodeSessionForTeacher(AssessmentSession session) {
    final jsonBytes = utf8.encode(jsonEncode(session.toJson()));
    final compressed = gzip.encode(jsonBytes);
    return '$resultPrefix${base64UrlEncode(compressed)}';
  }

  static AssessmentSession? decodeStudentResult(String rawInput) {
    try {
      final trimmed = rawInput.trim();
      Map<String, dynamic> map;
      if (trimmed.startsWith(resultPrefix)) {
        final b64 = trimmed.substring(resultPrefix.length).trim();
        final compressed = base64Url.decode(b64);
        map = jsonDecode(utf8.decode(gzip.decode(compressed)))
            as Map<String, dynamic>;
      } else {
        map = jsonDecode(trimmed) as Map<String, dynamic>;
      }
      return AssessmentSession.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  static String generateShortCode(String subject) {
    final now = DateTime.now().millisecondsSinceEpoch % 900 + 100;
    final prefix = switch (subject) {
      'العلوم' || 'الأحياء' => 'BIO',
      'الفيزياء' => 'PHY',
      'الكيمياء' => 'CHM',
      'الرياضيات' => 'MTH',
      'التاريخ' => 'HIS',
      'الجغرافيا' => 'GEO',
      'اللغة العربية' => 'ARB',
      'اللغة الإنجليزية' => 'ENG',
      _ => 'FAH',
    };
    return '$prefix-$now';
  }

  /// Parse questions from Excel (.xlsx) bytes.
  /// Expected column order: السؤال | الإجابة النموذجية | العناصر الأساسية (اختياري) | الصعوبة (اختياري) | الوحدة (اختياري) | شرح مبسط (اختياري)
  static List<Question> parseExcelBytes(
    Uint8List bytes, {
    required String bankId,
    String defaultUnit = 'مستورد من Excel',
  }) {
    final excel = Excel.decodeBytes(bytes);
    final questions = <Question>[];
    for (final sheetName in excel.tables.keys) {
      final sheet = excel.tables[sheetName];
      if (sheet == null) continue;
      for (var r = 0; r < sheet.rows.length; r++) {
        final row = sheet.rows[r]
            .map((cell) => cell?.value?.toString().trim() ?? '')
            .toList();
        if (row.length < 2) continue;
        // Skip header row
        if (r == 0 && _looksLikeHeader(row[0], row[1])) continue;
        final q = _questionFromColumns(row, bankId: bankId, defaultUnit: defaultUnit);
        if (q != null) questions.add(q);
      }
    }
    return questions;
  }

  /// Parse questions from CSV bytes (supports UTF-8 BOM and auto-detects delimiter)
  static List<Question> parseCsvBytes(
    Uint8List bytes, {
    required String bankId,
    String defaultUnit = 'مستورد من CSV',
  }) {
    var content = utf8.decode(bytes, allowMalformed: true);
    // Strip UTF-8 BOM if present
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }
    final rows = Csv(autoDetect: true, skipEmptyLines: true).decode(content);
    final questions = <Question>[];
    for (var r = 0; r < rows.length; r++) {
      final row = rows[r].map((e) => e.toString().trim()).toList();
      if (row.length < 2) continue;
      if (r == 0 && _looksLikeHeader(row[0], row[1])) continue;
      final q = _questionFromColumns(row, bankId: bankId, defaultUnit: defaultUnit);
      if (q != null) questions.add(q);
    }
    return questions;
  }

  /// Extract text from PDF bytes using pure-Dart Syncfusion PDF extractor
  static String extractPdfText(Uint8List bytes) {
    final document = PdfDocument(inputBytes: bytes);
    try {
      final extractor = PdfTextExtractor(document);
      return extractor.extractText();
    } finally {
      document.dispose();
    }
  }

  static Future<List<Question>> parsePdfBytes(
    Uint8List bytes, {
    required String bankId,
    required String defaultUnit,
    String apiKey = '',
  }) async {
    final text = extractPdfText(bytes);
    if (text.trim().isEmpty) return [];
    return GeminiAiService.generateQuestionsFromNotes(
      bankId: bankId,
      notesText: text,
      defaultUnit: defaultUnit,
      apiKey: apiKey,
      maxQuestions: 12,
    );
  }

  static bool _looksLikeHeader(String col0, String col1) {
    final c0 = col0.toLowerCase();
    final c1 = col1.toLowerCase();
    return c0.contains('سؤال') ||
        c0.contains('question') ||
        c1.contains('اجاب') ||
        c1.contains('إجاب') ||
        c1.contains('answer');
  }

  static Question? _questionFromColumns(
    List<String> cols, {
    required String bankId,
    required String defaultUnit,
  }) {
    final text = cols[0].trim();
    final answer = cols[1].trim();
    if (text.isEmpty || answer.isEmpty) return null;

    List<String> keys;
    if (cols.length >= 3 && cols[2].trim().isNotEmpty) {
      keys = cols[2]
          .split(RegExp(r'[;؛|،,]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    } else {
      keys = ArabicNlpEngine.extractKeyElements(answer);
    }

    final diff = cols.length >= 4
        ? Difficulty.fromString(cols[3])
        : Difficulty.medium;
    final unit = (cols.length >= 5 && cols[4].trim().isNotEmpty)
        ? cols[4].trim()
        : defaultUnit;
    final expl = (cols.length >= 6 && cols[5].trim().isNotEmpty)
        ? cols[5].trim()
        : null;

    return Question(
      id: _uuid.v4(),
      bankId: bankId,
      text: text,
      modelAnswer: answer,
      keyElements: keys,
      difficulty: diff,
      unitTag: unit,
      simplifiedExplanation: expl,
    );
  }

  /// Parse all questions & answers from a plain UTF-8 .txt file
  static List<Question> parseTxtBytes(
    Uint8List bytes, {
    required String bankId,
    String defaultUnit = 'مستورد من TXT',
  }) {
    var content = utf8.decode(bytes, allowMalformed: true);
    if (content.startsWith('\uFEFF')) {
      content = content.substring(1);
    }
    return GeminiAiService.parseNotesLocally(
      bankId: bankId,
      rawText: content,
      defaultUnit: defaultUnit,
    );
  }

  /// Export a ready-to-edit Arabic TXT template showing supported formats
  static String buildTxtTemplate() {
    return '''# نموذج ملف أسئلة وإجابات لتطبيق فَهيم (TXT)
# يمكنك حذف الأسطر التي تبدأ بـ # أو تركها، التطبيق يتجاهلها تلقائياً.

س: ما المقصود بعملية البناء الضوئي في النبات، وما أهم نواتجها؟
ج: هي عملية حيوية يقوم فيها النبات بامتصاص ضوء الشمس والماء وثاني أكسيد الكربون لتصنيع الغذاء (السكر) وإطلاق غاز الأكسجين.
العناصر: ضوء الشمس؛ الماء وثاني أكسيد الكربون؛ إنتاج الغذاء؛ إطلاق الأكسجين
الوحدة: البناء الضوئي
الصعوبة: سهل
شرح: النبات يصنع طعامه بنفسه باستخدام الشمس والماء ويطلق لنا الأكسجين.
---
س: ما وظيفة القلب في جسم الإنسان؟
ج: يضخ القلب الدم المحمل بالأكسجين والغذاء إلى جميع أنحاء الجسم عبر الأوعية الدموية.
الوحدة: الجهاز الدوري
الصعوبة: متوسط
---
# أو يمكنك كتابة كل سؤال وإجابة في سطر واحد مفصول بعلامة | :
ما وحدة بناء الكائن الحي؟ | الخلية هي وحدة البناء والوظيفة في جسم الكائن الحي | الخلية؛ وحدة البناء؛ وحدة الوظيفة | سهل | الخلية
''';
  }

  /// Export a CSV template string so teachers can easily fill it in Excel
  static String buildCsvTemplate() {
    final rows = [
      ['السؤال', 'الإجابة النموذجية', 'العناصر الأساسية', 'الصعوبة', 'الوحدة'],
      [
        'ما وظيفة القلب في جسم الإنسان؟',
        'يضخ القلب الدم المحمل بالأكسجين والغذاء إلى جميع أنحاء الجسم عبر الأوعية الدموية.',
        'ضخ الدم؛ الأكسجين والغذاء؛ الأوعية الدموية',
        'سهل',
        'الجهاز الدوري',
      ],
    ];
    return '\uFEFF${Csv().encode(rows)}';
  }
}
