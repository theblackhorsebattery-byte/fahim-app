import 'dart:math';
import '../models/evaluation_result.dart';
import '../models/question.dart';

/// On-device Arabic Semantic Evaluation Engine.
/// Evaluates actual comprehension rather than literal string equality using:
/// 1) Arabic text normalization (tashkeel, alef, ta marbuta, digits, colloquial mapping)
/// 2) Light Arabic stemming
/// 3) Academic & general Arabic synonym/concept clusters
/// 4) Weighted key-element semantic matching
/// 5) Cosine similarity + character n-gram Dice similarity
/// 6) Negation conflict detection
class ArabicNlpEngine {
  static final RegExp _diacritics = RegExp(r'[\u0610-\u061A\u064B-\u065F\u0670\u0640]');
  static final RegExp _nonWord = RegExp(r'[^\u0600-\u06FFa-zA-Z0-9\s]');
  static final RegExp _spaces = RegExp(r'\s+');

  static const Set<String> _stopWords = {
    'في', 'من', 'علي', 'الى', 'إلى', 'عن', 'مع', 'بين', 'حتي', 'حتى',
    'هذا', 'هذه', 'هؤلاء', 'ذلك', 'تلك', 'اولئك', 'الذي', 'التي', 'الذين',
    'اللاتي', 'هو', 'هي', 'هم', 'هن', 'نحن', 'انا', 'انت', 'انتم',
    'ان', 'أن', 'إن', 'انه', 'إنها', 'انها', 'كان', 'كانت', 'يكون', 'تكون',
    'صار', 'اصبح', 'ليس', 'قد', 'لقد', 'ثم', 'او', 'أو', 'أم', 'ام',
    'بل', 'لكن', 'و', 'ف', 'ب', 'ل', 'ك', 'كما', 'مثل', 'اي', 'أي',
    'كل', 'بعض', 'غير', 'سوي', 'عبر', 'خلال', 'نحو', 'عند', 'لدى',
    'منذ', 'حيث', 'اذا', 'إذا', 'لو', 'لولا', 'كي', 'لكي', 'لان', 'لأن',
    'بما', 'فيما', 'مما', 'عما', 'وهو', 'وهي', 'وذلك', 'وتقوم', 'يقوم',
    'تقوم', 'يتم', 'تتم', 'بشكل', 'جدا', 'فقط', 'اكثر', 'اقل', 'الامر',
    'يعني', 'ده', 'دي', 'دول', 'اللي', 'علشان', 'عشان', 'برضو', 'بتاع',
    'بتاعة', 'فيه', 'فيها', 'خالص', 'قوي', 'حاجة', 'الشيء', 'شيء',
    'ما', 'ماذا', 'كيف', 'لماذا', 'متى', 'اين', 'أين', 'كم', 'هل',
    'تعتبر', 'يعتبر', 'تعد', 'يعد', 'وهذا', 'وهذه', 'لها', 'له', 'لهم',
    'بها', 'به', 'بهم', 'منها', 'منه', 'عنها', 'عنه',
    'غاز', 'عمليه', 'عملية', 'حيويه', 'حيوية', 'ماده', 'مادة',
  };

  /// Colloquial Arabic (Egyptian, Gulf, Levantine) -> Standard normalization
  static const Map<String, String> _colloquialMap = {
    'ميه': 'ماء',
    'الميه': 'ماء',
    'ماية': 'ماء',
    'مية': 'ماء',
    'اكله': 'غذاء',
    'أكله': 'غذاء',
    'اكل': 'غذاء',
    'يعمل': 'انتاج',
    'بيعمل': 'انتاج',
    'بتعمل': 'انتاج',
    'عمل': 'انتاج',
    'شمس': 'ضوء',
    'الشمس': 'الضوء',
    'نور': 'ضوء',
    'بياخد': 'امتصاص',
    'ياخد': 'امتصاص',
    'بتاخد': 'امتصاص',
    'هوا': 'هواء',
    'نفس': 'تنفس',
    'بيحول': 'تحويل',
    'يتحول': 'تحويل',
    'بيطلع': 'اطلاق',
    'يطلع': 'اطلاق',
    'بتطلع': 'اطلاق',
    'طلع': 'اطلاق',
    'بسبب': 'سبب',
    'عشان': 'بسبب',
    'علشان': 'بسبب',
    'كتير': 'كثير',
    'كبيره': 'كبير',
    'صغيره': 'صغير',
    'قليل': 'نقص',
    'بيقل': 'يقل',
    'بيزيد': 'يزيد',
    'يزود': 'زيادة',
    'يزيد': 'زيادة',
    'يقلل': 'نقصان',
    'يقل': 'نقصان',
    'بيروح': 'ينتقل',
    'يموت': 'موت',
    'بيموت': 'موت',
    'يتكسر': 'تفكك',
    'يخزن': 'تخزين',
    'بيخزن': 'تخزين',
    'بتخزن': 'تخزين',
    'يشد': 'يجذب',
    'بتشد': 'تجذب',
    'بيشد': 'يجذب',
    'وزنه': 'الوزن',
    'سرعته': 'السرعة',
    'حركته': 'الحركة',
    'بتلف': 'تدور',
    'بيلف': 'يدور',
    'يلف': 'يدور',
    'شغل': 'عمل',
    'دوا': 'دواء',
    'تعب': 'مرض',
    'عيا': 'مرض',
    'فلوس': 'مال',
    'حرب': 'قتال',
    'بلد': 'دولة',
    'حكم': 'سلطة',
  };

  static const Set<String> _negationWords = {
    'لا', 'لم', 'لن', 'ليس', 'ليست', 'مش', 'موش', 'عدم', 'دون', 'بدون', 'نفي',
    'ما', 'غلط', 'مستحيل', 'ابدا', 'أبدا', 'ممنوع', 'عكس', 'يمنع',
  };

  /// Concept clusters where any word in the group maps to the canonical group key
  static const List<List<String>> _synonymClusters = [
    ['ضوء', 'شمس', 'اشعه', 'ضوئيه', 'ضوئي', 'اشعاع', 'اناره', 'شمسيه', 'ساطعه'],
    ['ماء', 'مياه', 'ميه', 'رطوبه', 'سائل', 'مائيه', 'هيدروجين'],
    ['غذاء', 'طعام', 'اكل', 'سكر', 'جلوكوز', 'نشا', 'مواد عضويه', 'مغذي', 'تغذيه', 'كربوهيدرات'],
    ['نبات', 'نباتات', 'شجر', 'اشجار', 'اعشاب', 'كائنات منتجه', 'نباتيه'],
    ['ورقه', 'اوراق', 'كلوروفيل', 'يخضور', 'بلاستيد', 'خضراء', 'اخضر'],
    ['اكسجين', 'اوكسجين', 'o2', 'أكسجين'],
    ['كربون', 'co2', 'ثاني اكسيد', 'ثاني أكسيد'],
    ['طاقه', 'قدره', 'شغل', 'حراره', 'حراري', 'كهرباء', 'كهربي', 'وقود', 'atp'],
    ['تحويل', 'تحول', 'تغيير', 'تغير', 'انتاج', 'توليد', 'تصنيع', 'صنع', 'تكوين', 'بناء', 'تخليق'],
    ['اطلاق', 'اخراج', 'تحرير', 'افراز', 'انبعاث', 'تصاعد', 'انتاج', 'توليد'],
    ['امتصاص', 'يمتص', 'اخذ', 'استقبال', 'التقاط', 'استيعاب'],
    ['تنفس', 'شهيق', 'زفير', 'تكسير', 'هدم', 'اكسده', 'حرق'],
    ['زياده', 'ارتفاع', 'نمو', 'تزايد', 'اكبر', 'تضخم', 'كثير', 'اعلي', 'تكبير', 'مضاعفه'],
    ['نقصان', 'انخفاض', 'تناقص', 'تراجع', 'قله', 'اقل', 'هبوط', 'تضاؤل', 'ضعف', 'فقدان'],
    ['سرعه', 'سريع', 'معدل', 'وتيره', 'تحرك'],
    ['قوه', 'دفع', 'شد', 'سحب', 'ضغط', 'مؤثر', 'قوة'],
    ['جاذبيه', 'جذب', 'ثقل', 'وزن', 'ارضيه', 'يجذب'],
    ['كتله', 'حجم', 'كميه ماده', 'ماده', 'وزن'],
    ['حركه', 'انتقال', 'سير', 'دوران', 'اهتزاز', 'تحرك', 'ازاحه'],
    ['سكون', 'ثبات', 'ثابت', 'مستقر', 'توقف', 'ساكن'],
    ['تسارع', 'عجله', 'تغير سرعه', 'تزايد سرعه'],
    ['احتكاك', 'مقاومه', 'اعاقه', 'تباطؤ'],
    ['خليه', 'خلايا', 'خلوي', 'وحده بناء', 'بنائيه', 'وظيفيه'],
    ['نواه', 'مركز', 'تحكم', 'اداره', 'معلومات وراثيه', 'dna'],
    ['غشاء', 'جدار', 'حاجز', 'حمايه', 'محيط', 'يحيط', 'بلازمي'],
    ['ثوره', 'انتفاضه', 'مقاومه', 'كفاح', 'نضال', 'حراك'],
    ['حريه', 'استقلال', 'تحرر', 'جلاء', 'سياده', 'خروج'],
    ['احتلال', 'استعمار', 'غزو', 'سيطره', 'عدوان', 'اجنبي'],
    ['حرب', 'معركه', 'قتال', 'صراع', 'مواجهه', 'غزوه'],
    ['سلام', 'معاهده', 'هدنه', 'صلح', 'اتفاقيه', 'اتفاق'],
    ['دوله', 'حكومه', 'سلطه', 'نظام', 'اداره', 'بلد', 'مملكه', 'جمهوريه'],
    ['اقتصاد', 'تجاره', 'مالي', 'زراعه', 'صناعه', 'ثروه', 'موارد', 'دخل'],
    ['عدل', 'مساواه', 'انصاف', 'حقوق', 'قانون', 'تشريع'],
    ['ظلم', 'فساد', 'استبداد', 'اضطهاد', 'سوء اوضاع', 'تردي'],
    ['تضخم', 'غلاء', 'ارتفاع اسعار', 'فقدان قيمه'],
    ['مبتدأ', 'مبتدا', 'مرفوع', 'جمله اسميه', 'اسم مرفوع'],
    ['خبر', 'متمم', 'يخبر', 'يكمل المعني'],
    ['فاعل', 'قام بالفعل', 'منفذ', 'اسم مرفوع'],
    ['مفعول', 'وقع عليه', 'منصوب'],
    ['سبب', 'عوامل', 'دوافع', 'دافع', 'اسباب', 'مقدمات'],
    ['نتيجه', 'اثر', 'ترتب', 'ادى', 'عواقب', 'انجازات', 'ثمار', 'اضرار'],
    ['هدف', 'غرض', 'اهميه', 'دور', 'وظيفه', 'فائده', 'غايه'],
    ['تشبيه', 'تصوير', 'مقارنه', 'مماثله', 'مشبه', 'مشبه به'],
    ['محيط', 'مجموع اطوال', 'اضلاع', 'اطار خارجي'],
    ['مساحه', 'طول في عرض', 'حيز', 'سطح داخلي'],
    ['زاويه', 'درجه', 'انفراج', 'قائمه', 'حاده', 'منفرجه'],
    ['مثلث', 'ثلاثه اضلاع', 'ثلاث اضلاع', '180'],
  ];

  static final Map<String, String> _wordToCluster = _buildClusterMap();

  static Map<String, String> _buildClusterMap() {
    final map = <String, String>{};
    for (var i = 0; i < _synonymClusters.length; i++) {
      final key = '__c$i';
      for (final word in _synonymClusters[i]) {
        final norm = normalize(word);
        map[norm] = key;
        final stem = stemArabic(norm);
        if (stem.length >= 2) {
          map[stem] = key;
        }
      }
    }
    return map;
  }

  /// Normalize Arabic text for semantic comparison
  static String normalize(String text) {
    var s = text.trim().toLowerCase();
    // Convert Arabic-Indic digits to ASCII
    const eastern = '٠١٢٣٤٥٦٧٨٩';
    for (var i = 0; i < eastern.length; i++) {
      s = s.replaceAll(eastern[i], i.toString());
    }
    // Remove diacritics & tatweel
    s = s.replaceAll(_diacritics, '');
    // Normalize alef forms
    s = s.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
    // Normalize ta marbuta & alef maqsura
    s = s.replaceAll('ة', 'ه');
    s = s.replaceAll('ى', 'ي');
    // Normalize hamza carriers lightly
    s = s.replaceAll('ؤ', 'و');
    s = s.replaceAll('ئ', 'ي');
    // Remove punctuation
    s = s.replaceAll(_nonWord, ' ');
    // Collapse whitespace
    s = s.replaceAll(_spaces, ' ').trim();
    return s;
  }

  /// Light Arabic stemmer keeping core root letters
  static String stemArabic(String word) {
    var w = word.trim();
    if (w.length <= 3) return w;

    // Strip common prefixes (longest first)
    const prefixes = ['وال', 'بال', 'كال', 'فال', 'لل', 'ال', 'وب', 'ول', 'وس', 'فب', 'فل'];
    for (final p in prefixes) {
      if (w.startsWith(p) && w.length - p.length >= 3) {
        w = w.substring(p.length);
        break;
      }
    }
    if (w.length > 4 && (w.startsWith('و') || w.startsWith('ف') || w.startsWith('ب') || w.startsWith('ل') || w.startsWith('ك'))) {
      w = w.substring(1);
    }

    // Strip common suffixes
    const suffixes = ['ات', 'ون', 'ين', 'ان', 'ها', 'هم', 'هن', 'كم', 'نا', 'يه', 'ه', 'ي', 'ت'];
    for (final suf in suffixes) {
      if (w.endsWith(suf) && w.length - suf.length >= 3) {
        w = w.substring(0, w.length - suf.length);
        break;
      }
    }

    // Strip verbal prefix ي / ت / ن / ا for 5+ letter verbs
    if (w.length >= 5 && (w.startsWith('ي') || w.startsWith('ت') || w.startsWith('ن'))) {
      w = w.substring(1);
    }

    return w;
  }

  static List<String> _tokenize(String text) {
    final norm = normalize(text);
    if (norm.isEmpty) return [];
    final raw = norm.split(' ');
    final tokens = <String>[];
    for (final t in raw) {
      if (t.isEmpty) continue;
      final mapped = _colloquialMap[t] != null ? normalize(_colloquialMap[t]!) : t;
      if (_stopWords.contains(mapped) || _stopWords.contains(t)) continue;
      if (mapped.length == 1 && !RegExp(r'[0-9]').hasMatch(mapped)) continue;
      tokens.add(mapped);
    }
    return tokens;
  }

  static Set<String> _expandToConcepts(List<String> tokens) {
    final result = <String>{};
    for (final tok in tokens) {
      result.add(tok);
      final stem = stemArabic(tok);
      result.add(stem);
      final cluster = _wordToCluster[tok] ?? _wordToCluster[stem];
      if (cluster != null) {
        result.add(cluster);
      }
    }
    return result;
  }

  static bool _hasNegation(String text) {
    final tokens = normalize(text).split(' ');
    return tokens.any((t) => _negationWords.contains(t));
  }

  /// Character trigram Dice coefficient for fuzzy typo tolerance
  static double _charDice(String a, String b) {
    final na = normalize(a).replaceAll(' ', '');
    final nb = normalize(b).replaceAll(' ', '');
    if (na.isEmpty || nb.isEmpty) return 0;
    if (na == nb) return 1;
    if (na.length < 3 || nb.length < 3) {
      return na == nb ? 1 : 0;
    }
    final gramsA = <String>{};
    final gramsB = <String>{};
    for (var i = 0; i <= na.length - 3; i++) {
      gramsA.add(na.substring(i, i + 3));
    }
    for (var i = 0; i <= nb.length - 3; i++) {
      gramsB.add(nb.substring(i, i + 3));
    }
    final inter = gramsA.intersection(gramsB).length;
    return (2.0 * inter) / (gramsA.length + gramsB.length);
  }

  /// Cosine similarity between two expanded token frequency vectors
  static double _cosineSimilarity(List<String> toksA, List<String> toksB) {
    if (toksA.isEmpty || toksB.isEmpty) return 0;
    List<String> canonicalize(List<String> toks) {
      return toks.map((t) {
        final s = stemArabic(t);
        return _wordToCluster[t] ?? _wordToCluster[s] ?? s;
      }).toList();
    }

    final a = canonicalize(toksA);
    final b = canonicalize(toksB);
    final freqA = <String, double>{};
    final freqB = <String, double>{};
    for (final w in a) {
      freqA[w] = (freqA[w] ?? 0) + 1;
    }
    for (final w in b) {
      freqB[w] = (freqB[w] ?? 0) + 1;
    }
    double dot = 0;
    double normA = 0;
    double normB = 0;
    freqA.forEach((k, v) {
      normA += v * v;
      if (freqB.containsKey(k)) {
        dot += v * freqB[k]!;
      }
    });
    for (final v in freqB.values) {
      normB += v * v;
    }
    if (normA == 0 || normB == 0) return 0;
    return dot / (sqrt(normA) * sqrt(normB));
  }

  static bool _fuzzyTokenMatch(String a, String b) {
    if (a == b) return true;
    final sa = stemArabic(a);
    final sb = stemArabic(b);
    if (sa == sb && sa.length >= 2) return true;
    final ca = _wordToCluster[a] ?? _wordToCluster[sa];
    final cb = _wordToCluster[b] ?? _wordToCluster[sb];
    if (ca != null && ca == cb) return true;
    if (sa.length >= 3 && sb.length >= 3) {
      if (sa.contains(sb) || sb.contains(sa)) return true;
      if (_charDice(sa, sb) >= 0.62) return true;
    }
    return false;
  }

  /// Auto-extract key elements from a model answer when none were supplied
  static List<String> extractKeyElements(String modelAnswer) {
    // Split by Arabic/Latin punctuation or conjunction phrases
    final parts = modelAnswer
        .split(RegExp(r'[،,;؛\.\n]+|\s+ثم\s+|\s+و(?:من ثم|كذلك|أيضا|ايضا)\s+'))
        .map((p) => p.trim())
        .where((p) => p.length >= 4)
        .toList();
    if (parts.length >= 2) {
      return parts.take(6).toList();
    }
    // Otherwise extract important content tokens
    final tokens = _tokenize(modelAnswer);
    final unique = <String>[];
    for (final t in tokens) {
      if (t.length >= 3 && !unique.contains(t)) {
        unique.add(t);
      }
    }
    return unique.take(5).toList();
  }

  /// Main semantic evaluation entry point (100% offline)
  static EvaluationResult evaluate(Question question, String studentAnswer) {
    final trimmed = studentAnswer.trim();
    if (trimmed.isEmpty) {
      return EvaluationResult(
        score: 0,
        masteryLevel: MasteryLevel.urgent,
        matchedPoints: const [],
        missingPoints: question.keyElements.isNotEmpty
            ? question.keyElements
            : extractKeyElements(question.modelAnswer),
        feedback: 'لم يتم إدخال إجابة. حاول كتابة أو نطق الفكرة الأساسية ولو بإيجاز.',
        simplifiedExplanation: question.simplifiedExplanation ??
            'تعتمد الإجابة الصحيحة على النقاط التالية: ${question.modelAnswer}',
        engineUsed: 'offline_semantic',
        semanticSimilarity: 0,
        keyElementCoverage: 0,
      );
    }

    final normStudent = normalize(trimmed);
    final normModel = normalize(question.modelAnswer);

    // Exact or near-exact check
    if (normStudent == normModel) {
      final elems = question.keyElements.isNotEmpty
          ? question.keyElements
          : extractKeyElements(question.modelAnswer);
      return EvaluationResult(
        score: 100,
        masteryLevel: MasteryLevel.mastered,
        matchedPoints: elems,
        missingPoints: const [],
        feedback: 'ممتاز! إجابة دقيقة ومكتملة تغطي الفكرة النموذجية بالكامل.',
        simplifiedExplanation:
            question.simplifiedExplanation ?? question.modelAnswer,
        engineUsed: 'offline_semantic',
        semanticSimilarity: 1.0,
        keyElementCoverage: 1.0,
      );
    }

    final studentTokens = _tokenize(trimmed);
    final modelTokens = _tokenize(question.modelAnswer);
    final studentConcepts = _expandToConcepts(studentTokens);

    // Check semantic similarity (cosine + char dice + recall overlap)
    final cosine = _cosineSimilarity(studentTokens, modelTokens);
    final dice = _charDice(trimmed, question.modelAnswer);

    int modelHits = 0;
    for (final mt in modelTokens) {
      if (studentTokens.any((st) => _fuzzyTokenMatch(st, mt))) {
        modelHits++;
      }
    }
    final modelRecall = modelTokens.isEmpty ? 0.0 : modelHits / modelTokens.length;
    final semanticSim = (cosine * 0.45 + modelRecall * 0.40 + dice * 0.15).clamp(0.0, 1.0);

    // Evaluate key elements individually
    final elements = question.keyElements.isNotEmpty
        ? question.keyElements
        : extractKeyElements(question.modelAnswer);

    final matched = <String>[];
    final missing = <String>[];
    double elementScoreSum = 0;

    for (final element in elements) {
      final normEl = normalize(element);
      if (normEl.isEmpty) continue;
      if (normStudent.contains(normEl)) {
        matched.add(element);
        elementScoreSum += 1.0;
        continue;
      }
      final elTokens = _tokenize(element);
      if (elTokens.isEmpty) continue;

      final elConcepts = _expandToConcepts(elTokens);
      int hits = 0;
      for (final et in elTokens) {
        final stem = stemArabic(et);
        final cluster = _wordToCluster[et] ?? _wordToCluster[stem];
        if (studentConcepts.contains(et) ||
            studentConcepts.contains(stem) ||
            (cluster != null && studentConcepts.contains(cluster)) ||
            studentTokens.any((st) => _fuzzyTokenMatch(st, et))) {
          hits++;
        }
      }
      final ratio = hits / elTokens.length;
      final elCosine = _cosineSimilarity(studentTokens, elTokens);
      final combined = max(ratio, elCosine);

      // Check synonym concept intersection too
      final conceptMatch = elConcepts
          .where((c) => c.startsWith('__c'))
          .any((c) => studentConcepts.contains(c));

      if (combined >= 0.55 || (elTokens.length == 1 && hits == 1) || (elTokens.length <= 2 && conceptMatch && hits >= 1)) {
        matched.add(element);
        elementScoreSum += min(1.0, combined + 0.25);
      } else if (combined >= 0.30 || conceptMatch) {
        // Partial match: credit half
        elementScoreSum += 0.45;
        missing.add('$element (ذُكر بشكل جزئي)');
      } else {
        missing.add(element);
      }
    }

    final keyCoverage =
        elements.isEmpty ? semanticSim : (elementScoreSum / elements.length).clamp(0.0, 1.0);

    // Length & completeness factor (avoid rewarding 1-word lucky guesses)
    double completeness = 1.0;
    if (studentTokens.isEmpty) {
      completeness = 0.1;
    } else if (modelTokens.length >= 5 && studentTokens.length < 2) {
      completeness = 0.45;
    } else if (modelTokens.length >= 7 && studentTokens.length < 3) {
      completeness = 0.72;
    }

    // Negation polarity check
    final modelNeg = _hasNegation(question.modelAnswer);
    final studentNeg = _hasNegation(trimmed);
    final negationMismatch = modelNeg != studentNeg && studentTokens.length >= 2 && semanticSim > 0.25;

    // Combine weighted score
    double rawScore = (keyCoverage * 58.0 + semanticSim * 34.0 + (completeness * 8.0));

    // Boost when student covered ALL key elements clearly with own phrasing
    if (missing.isEmpty && matched.isNotEmpty && !negationMismatch) {
      rawScore = max(rawScore, 88.0 + min(10.0, semanticSim * 12.0));
    }
    // Slight penalty for negation conflict
    if (negationMismatch) {
      rawScore *= 0.58;
    }
    // Apply completeness scaling
    if (completeness < 0.8) {
      rawScore *= (0.65 + completeness * 0.35);
    }

    final finalScore = rawScore.round().clamp(0, 100).toDouble();
    final level = MasteryLevel.fromScore(finalScore);

    // Build tailored Arabic feedback
    final feedback = _buildFeedback(
      level: level,
      score: finalScore,
      matched: matched,
      missing: missing,
      negationMismatch: negationMismatch,
    );

    final simplified = question.simplifiedExplanation?.trim().isNotEmpty == true
        ? question.simplifiedExplanation!.trim()
        : 'الفكرة الجوهرية ببساطة: ${question.modelAnswer}';

    return EvaluationResult(
      score: finalScore,
      masteryLevel: level,
      matchedPoints: matched,
      missingPoints: missing,
      feedback: feedback,
      simplifiedExplanation: simplified,
      engineUsed: 'offline_semantic',
      semanticSimilarity: semanticSim,
      keyElementCoverage: keyCoverage,
      negationWarning: negationMismatch,
    );
  }

  static String _buildFeedback({
    required MasteryLevel level,
    required double score,
    required List<String> matched,
    required List<String> missing,
    required bool negationMismatch,
  }) {
    if (negationMismatch) {
      return 'تنبيه: لاحظنا استخدام نفي قد يعكس معنى الإجابة النموذجية. راجع صياغة العلاقة الأساسية وأعد المحاولة.';
    }
    switch (level) {
      case MasteryLevel.mastered:
        if (missing.isEmpty) {
          return 'رائع جداً! استيعابك مكتمل للمفهوم، وقد أصبت جميع العناصر الأساسية بدقة ووضوح.';
        }
        return 'إجابة ممتازة (${score.round()}%) وتُظهر فهماً قوياً. لتحقيق الكمال يمكنك أيضاً ذكر: ${missing.first}.';
      case MasteryLevel.partial:
        final hitPart = matched.isNotEmpty
            ? 'أصبت في (${matched.length}) عناصر أساسية'
            : 'أصبت الفكرة العامة';
        final missPart = missing.isNotEmpty
            ? '، لكنك تحتاج لتوضيح: ${missing.take(2).join('، ')}.'
            : '، لكن الإجابة تحتاج لمزيد من التحديد والدقة.';
        return 'فهم جيد جزئياً ($hitPart)$missPart';
      case MasteryLevel.urgent:
      case MasteryLevel.unseen:
        return 'تحتاج هذه النقطة لمراجعة سريعة. اطّلع على الإجابة النموذجية والشرح المبسط بالأسفل، ثم أعد اختبار نفسك عليها.';
    }
  }
}
