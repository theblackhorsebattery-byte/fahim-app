import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../models/evaluation_result.dart';
import '../models/question.dart';
import 'arabic_nlp_engine.dart';

/// Optional Gemini API service for LLM-powered semantic evaluation
/// and automatic conversion of Arabic study notes into Q&A pairs.
/// Automatically falls back to the on-device ArabicNlpEngine when offline
/// or when no API key is configured.
class GeminiAiService {
  static const String _model = 'gemini-2.5-flash';
  static const _uuid = Uuid();

  static Future<EvaluationResult> evaluateAnswer({
    required Question question,
    required String studentAnswer,
    required String apiKey,
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty || studentAnswer.trim().isEmpty) {
      return ArabicNlpEngine.evaluate(question, studentAnswer);
    }

    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$cleanKey',
      );
      final prompt = '''
أنت معلم خبير متخصص في تقييم فهم الطلاب باللغة العربية (سواء كتب الطالب بالفصحى أو باللهجة الدارجة مثل المصرية أو الخليجية أو الشامية).
قيّم مدى فهم الطالب مقارنة بالإجابة النموذجية اعتماداً على المعنى الدلالي وليس التطابق الحرفي.

السؤال: ${question.text}
الإجابة النموذجية: ${question.modelAnswer}
العناصر الأساسية المطلوبة: ${question.keyElements.join(' | ')}
إجابة الطالب: $studentAnswer

أجب بصيغة JSON فقط بدون أي نص إضافي أو علامات Markdown بالشكل التالي:
{
  "score": <رقم من 0 إلى 100>,
  "matchedPoints": ["نقطة صحيحة ذكرها الطالب", ...],
  "missingPoints": ["نقطة مفقودة أو غير دقيقة", ...],
  "feedback": "تغذية راجعة تصحيحية مختصرة ومشجعة بالعربية",
  "simplifiedExplanation": "شرح مبسط للمفهوم يسهل حفظه"
}
''';

      final response = await http
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt}
                  ]
                }
              ],
              'generationConfig': {
                'temperature': 0.2,
                'responseMimeType': 'application/json',
              },
            }),
          )
          .timeout(const Duration(seconds: 18));

      if (response.statusCode != 200) {
        return ArabicNlpEngine.evaluate(question, studentAnswer);
      }

      final body = jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
      final candidates = body['candidates'] as List<dynamic>?;
      final text = candidates?.firstOrNull?['content']?['parts']?.firstOrNull?[
              'text'] as String? ??
          '';
      if (text.isEmpty) {
        return ArabicNlpEngine.evaluate(question, studentAnswer);
      }

      final cleaned = text
          .replaceAll(RegExp(r'^```json\s*'), '')
          .replaceAll(RegExp(r'\s*```$'), '')
          .trim();
      final parsed = jsonDecode(cleaned) as Map<String, dynamic>;
      final score =
          ((parsed['score'] as num?)?.toDouble() ?? 0).clamp(0.0, 100.0);

      return EvaluationResult(
        score: score,
        masteryLevel: MasteryLevel.fromScore(score),
        matchedPoints: (parsed['matchedPoints'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        missingPoints: (parsed['missingPoints'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        feedback: parsed['feedback'] as String? ??
            'تم تقييم إجابتك دلالياً بالذكاء الاصطناعي.',
        simplifiedExplanation: parsed['simplifiedExplanation'] as String? ??
            question.simplifiedExplanation ??
            question.modelAnswer,
        engineUsed: 'gemini_ai',
        semanticSimilarity: score / 100.0,
        keyElementCoverage: score / 100.0,
      );
    } catch (_) {
      return ArabicNlpEngine.evaluate(question, studentAnswer);
    }
  }

  /// Convert Arabic study notes into structured Question objects via Gemini,
  /// with automatic fallback to local smart heuristic parser.
  static Future<List<Question>> generateQuestionsFromNotes({
    required String bankId,
    required String notesText,
    required String defaultUnit,
    required String apiKey,
    int maxQuestions = 8,
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isNotEmpty) {
      try {
        final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$cleanKey',
        );
        final prompt = '''
حوّل الملاحظات الدراسية التالية إلى $maxQuestions أسئلة تقييم فهم (مقالية قصيرة ومفاهيمية) مع إجاباتها النموذجية وعناصرها الأساسية باللغة العربية.

النص:
$notesText

أعد النتيجة كمصفوفة JSON فقط بدون أي شرح خارجي:
[
  {
    "text": "نص السؤال",
    "modelAnswer": "الإجابة النموذجية الواضحة",
    "keyElements": ["عنصر 1", "عنصر 2", "عنصر 3"],
    "difficulty": "easy|medium|hard",
    "unitTag": "اسم الدرس أو الوحدة",
    "simplifiedExplanation": "شرح مبسط للمفهوم"
  }
]
''';
        final response = await http
            .post(
              url,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'contents': [
                  {
                    'parts': [
                      {'text': prompt}
                    ]
                  }
                ],
                'generationConfig': {
                  'temperature': 0.3,
                  'responseMimeType': 'application/json',
                },
              }),
            )
            .timeout(const Duration(seconds: 25));

        if (response.statusCode == 200) {
          final body = jsonDecode(utf8.decode(response.bodyBytes))
              as Map<String, dynamic>;
          final text = body['candidates']?.firstOrNull?['content']?['parts']
                  ?.firstOrNull?['text'] as String? ??
              '';
          final cleaned = text
              .replaceAll(RegExp(r'^```json\s*'), '')
              .replaceAll(RegExp(r'\s*```$'), '')
              .trim();
          final list = jsonDecode(cleaned) as List<dynamic>;
          final out = <Question>[];
          for (final item in list) {
            if (item is Map<String, dynamic>) {
              final qText = (item['text'] as String? ?? '').trim();
              final ans = (item['modelAnswer'] as String? ?? '').trim();
              if (qText.isEmpty || ans.isEmpty) continue;
              out.add(Question(
                id: _uuid.v4(),
                bankId: bankId,
                text: qText,
                modelAnswer: ans,
                keyElements: (item['keyElements'] as List<dynamic>?)
                        ?.map((e) => e.toString().trim())
                        .where((e) => e.isNotEmpty)
                        .toList() ??
                    ArabicNlpEngine.extractKeyElements(ans),
                difficulty: Difficulty.fromString(item['difficulty'] as String?),
                unitTag: (item['unitTag'] as String?)?.trim().isNotEmpty == true
                    ? (item['unitTag'] as String).trim()
                    : defaultUnit,
                simplifiedExplanation: item['simplifiedExplanation'] as String?,
              ));
            }
          }
          if (out.isNotEmpty) return out;
        }
      } catch (_) {
        // Fall through to local parser
      }
    }

    return parseNotesLocally(
      bankId: bankId,
      rawText: notesText,
      defaultUnit: defaultUnit,
    );
  }

  /// Smart local Arabic TXT / notes-to-Q&A converter (works 100% offline).
  /// Supports:
  /// 1) Explicit Q/A pairs with optional metadata:
  ///    س: ... (or س1: / السؤال: / Q:)
  ///    ج: ... (or الإجابة: / الحل: / A:)
  ///    العناصر: عنصر1؛ عنصر2 (optional)
  ///    الوحدة: الدرس الأول (optional)
  ///    الصعوبة: سهل|متوسط|متقدم (optional)
  ///    شرح: شرح مبسط (optional)
  /// 2) Single-line separated pairs: "السؤال | الإجابة | العناصر | الصعوبة | الوحدة" or "::" or "=>" or tab
  /// 3) Blank-line separated Q&A blocks where first line ends with ؟/?
  /// 4) Colon definitions: "البناء الضوئي: عملية يقوم فيها النبات..."
  /// 5) Paragraph sentences turned into comprehension prompts
  static List<Question> parseNotesLocally({
    required String bankId,
    required String rawText,
    required String defaultUnit,
  }) {
    final cleanedRaw = rawText.replaceAll('\uFEFF', '').trim();
    if (cleanedRaw.isEmpty) return [];

    final questions = <Question>[];
    final rawLines = cleanedRaw.split(RegExp(r'\r?\n'));
    final lines = rawLines
        .map((l) => l.trim())
        .where((l) =>
            l.isNotEmpty &&
            !RegExp(r'^[-=_*]{3,}$').hasMatch(l) &&
            !l.startsWith('#'))
        .toList();

    // Strategy 1: Explicit Q / A markers with optional metadata tags
    String? currentQ;
    final qaBuffer = StringBuffer();
    List<String> currentKeys = [];
    String? currentUnit;
    Difficulty? currentDiff;
    String? currentExplain;
    bool inAnswer = false;

    final qMarker = RegExp(
      r'^(?:(?:س|سؤال|السؤال|q|question)\s*\d*|\d+\s*[\.\-\)])\s*[:\-–.]?\s*(.+)',
      caseSensitive: false,
    );
    final explicitQPrefix = RegExp(
      r'^(?:س|سؤال|السؤال|q|question)\s*\d*\s*[:\-–.]',
      caseSensitive: false,
    );
    final aMarker = RegExp(
      r'^(?:ج|جواب|الجواب|اجابة|إجابة|الاجابة|الإجابة|الحل|a|answer)\s*\d*\s*[:\-–.]\s*(.+)',
      caseSensitive: false,
    );
    final keysMarker = RegExp(
      r'^(?:العناصر|عناصر|الكلمات المفتاحية|كلمات مفتاحية|مفتاحية|keys|keywords)\s*[:\-–]\s*(.+)',
      caseSensitive: false,
    );
    final unitMarker = RegExp(
      r'^(?:الوحدة|وحدة|الدرس|درس|الموضوع|موضوع|unit|topic)\s*[:\-–]\s*(.+)',
      caseSensitive: false,
    );
    final diffMarker = RegExp(
      r'^(?:الصعوبة|صعوبة|المستوى|مستوى|difficulty)\s*[:\-–]\s*(.+)',
      caseSensitive: false,
    );
    final explainMarker = RegExp(
      r'^(?:الشرح|شرح|شرح مبسط|ملاحظة|توضيح|explanation)\s*[:\-–]\s*(.+)',
      caseSensitive: false,
    );

    void flushQa() {
      if (currentQ != null && qaBuffer.toString().trim().isNotEmpty) {
        final ans = qaBuffer.toString().trim();
        final resolvedKeys = currentKeys.isNotEmpty
            ? currentKeys
            : ArabicNlpEngine.extractKeyElements(ans);
        questions.add(Question(
          id: _uuid.v4(),
          bankId: bankId,
          text: currentQ!.trim(),
          modelAnswer: ans,
          keyElements: resolvedKeys,
          difficulty: currentDiff ?? Difficulty.medium,
          unitTag: (currentUnit?.trim().isNotEmpty == true)
              ? currentUnit!.trim()
              : defaultUnit,
          simplifiedExplanation: (currentExplain?.trim().isNotEmpty == true)
              ? currentExplain!.trim()
              : null,
        ));
      }
      currentQ = null;
      qaBuffer.clear();
      currentKeys = [];
      currentUnit = null;
      currentDiff = null;
      currentExplain = null;
      inAnswer = false;
    }

    for (final line in lines) {
      if (currentQ != null) {
        final kMatch = keysMarker.firstMatch(line);
        if (kMatch != null) {
          currentKeys = kMatch
              .group(1)!
              .split(RegExp(r'[;؛|،,]'))
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList();
          inAnswer = false;
          continue;
        }
        final uMatch = unitMarker.firstMatch(line);
        if (uMatch != null) {
          currentUnit = uMatch.group(1)!.trim();
          inAnswer = false;
          continue;
        }
        final dMatch = diffMarker.firstMatch(line);
        if (dMatch != null) {
          currentDiff = Difficulty.fromString(dMatch.group(1)!.trim());
          inAnswer = false;
          continue;
        }
        final eMatch = explainMarker.firstMatch(line);
        if (eMatch != null) {
          currentExplain = eMatch.group(1)!.trim();
          inAnswer = false;
          continue;
        }
        final aMatch = aMarker.firstMatch(line);
        if (aMatch != null) {
          inAnswer = true;
          if (qaBuffer.isNotEmpty) qaBuffer.write(' ');
          qaBuffer.write(aMatch.group(1)!.trim());
          continue;
        }
      }

      final qMatch = qMarker.firstMatch(line);
      if (qMatch != null &&
          (explicitQPrefix.hasMatch(line) ||
              line.contains('؟') ||
              line.contains('?'))) {
        flushQa();
        currentQ = qMatch.group(1)!.trim();
        continue;
      }

      if (inAnswer) {
        qaBuffer.write(' $line');
      } else if (currentQ != null && qaBuffer.isEmpty && !line.contains(':')) {
        // Continuation of a multi-line question before answer starts
        currentQ = '${currentQ!} $line';
      }
    }
    flushQa();
    if (questions.isNotEmpty) return questions;

    // Strategy 2: Single-line delimited pairs (|, ::, =>, or tab)
    for (final line in lines) {
      List<String> parts = [];
      if (line.contains('|')) {
        parts = line.split('|').map((p) => p.trim()).toList();
      } else if (line.contains('::')) {
        parts = line.split('::').map((p) => p.trim()).toList();
      } else if (line.contains('=>')) {
        parts = line.split('=>').map((p) => p.trim()).toList();
      } else if (line.contains('\t')) {
        parts = line.split('\t').map((p) => p.trim()).toList();
      }

      if (parts.length >= 2 && parts[0].length >= 3 && parts[1].length >= 2) {
        final qText = parts[0].replaceFirst(RegExp(r'^\d+[\.\-\)]\s*'), '').trim();
        final ans = parts[1].trim();
        if (qText.isEmpty || ans.isEmpty) continue;
        final lowerQ = qText.toLowerCase();
        if (lowerQ == 'السؤال' || lowerQ == 'question') continue;

        final keys = (parts.length >= 3 && parts[2].isNotEmpty)
            ? parts[2]
                .split(RegExp(r'[;؛،,]'))
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList()
            : ArabicNlpEngine.extractKeyElements(ans);
        final diff = parts.length >= 4 && parts[3].isNotEmpty
            ? Difficulty.fromString(parts[3])
            : Difficulty.medium;
        final unit = (parts.length >= 5 && parts[4].isNotEmpty)
            ? parts[4]
            : defaultUnit;
        final expl = (parts.length >= 6 && parts[5].isNotEmpty)
            ? parts[5]
            : null;
        questions.add(Question(
          id: _uuid.v4(),
          bankId: bankId,
          text: qText,
          modelAnswer: ans,
          keyElements: keys,
          difficulty: diff,
          unitTag: unit,
          simplifiedExplanation: expl,
        ));
      }
    }
    if (questions.isNotEmpty) return questions;

    // Strategy 3: Blank-line separated Q&A blocks (first line ends with ؟ or ?)
    final blocks = cleanedRaw.split(RegExp(r'\r?\n\s*\r?\n+'));
    for (final block in blocks) {
      final bLines = block
          .split(RegExp(r'\r?\n'))
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty && !l.startsWith('#') && !RegExp(r'^[-=_*]{3,}$').hasMatch(l))
          .toList();
      if (bLines.length >= 2 &&
          (bLines.first.endsWith('؟') || bLines.first.endsWith('?'))) {
        final qText = bLines.first.replaceFirst(RegExp(r'^\d+[\.\-\)]\s*'), '').trim();
        final ans = bLines.skip(1).join(' ').trim();
        if (qText.isNotEmpty && ans.isNotEmpty) {
          questions.add(Question(
            id: _uuid.v4(),
            bankId: bankId,
            text: qText,
            modelAnswer: ans,
            keyElements: ArabicNlpEngine.extractKeyElements(ans),
            unitTag: defaultUnit,
          ));
        }
      }
    }
    if (questions.isNotEmpty) return questions;

    // Strategy 4: Term: Definition lines
    for (final line in lines) {
      final cleanLine = line.replaceFirst(RegExp(r'^[•\-\*\d\.\)\s]+'), '').trim();
      final colonIdx = cleanLine.indexOf(':');
      if (colonIdx > 2 && colonIdx < 60) {
        final term = cleanLine.substring(0, colonIdx).trim();
        final def = cleanLine.substring(colonIdx + 1).trim();
        if (term.isNotEmpty && def.length >= 10) {
          final qText = term.endsWith('؟') || term.endsWith('?')
              ? term
              : 'ما المقصود بـ «$term»؟ وضّح بأسلوبك.';
          questions.add(Question(
            id: _uuid.v4(),
            bankId: bankId,
            text: qText,
            modelAnswer: def,
            keyElements: ArabicNlpEngine.extractKeyElements(def),
            unitTag: defaultUnit,
          ));
        }
      }
    }
    if (questions.isNotEmpty) return questions;

    // Strategy 5: Split informative sentences into study prompts
    final sentences = cleanedRaw
        .split(RegExp(r'[\.\n؟]+'))
        .map((s) => s.trim())
        .where((s) => s.split(' ').length >= 5)
        .take(15)
        .toList();
    for (final s in sentences) {
      final words = s.split(RegExp(r'\s+'));
      final topic = words.take(minInt(4, words.length)).join(' ');
      questions.add(Question(
        id: _uuid.v4(),
        bankId: bankId,
        text: 'اشرح الفكرة المرتبطة بـ «$topic...» وما أهم عناصرها؟',
        modelAnswer: s,
        keyElements: ArabicNlpEngine.extractKeyElements(s),
        unitTag: defaultUnit,
      ));
    }

    return questions;
  }

  static int minInt(int a, int b) => a < b ? a : b;
}
