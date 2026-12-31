import 'dart:convert';
import 'dart:typed_data';
import 'package:fahim_app/models/question.dart';
import 'package:fahim_app/models/question_bank.dart';
import 'package:fahim_app/services/arabic_nlp_engine.dart';
import 'package:fahim_app/services/gemini_ai_service.dart';
import 'package:fahim_app/services/import_export_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ArabicNlpEngine semantic evaluation', () {
    const bioQuestion = Question(
      id: 'q1',
      bankId: 'b1',
      text: 'ما المقصود بعملية البناء الضوئي في النبات، وما أهم نواتجها؟',
      modelAnswer:
          'هي عملية حيوية يقوم فيها النبات بامتصاص ضوء الشمس والماء وثاني أكسيد الكربون لتصنيع الغذاء (السكر) وإطلاق غاز الأكسجين.',
      keyElements: [
        'امتصاص ضوء الشمس',
        'الماء وثاني أكسيد الكربون',
        'إنتاج الغذاء أو السكر',
        'إطلاق غاز الأكسجين',
      ],
    );

    test('scores colloquial Egyptian voice answer as mastered', () {
      final result = ArabicNlpEngine.evaluate(
        bioQuestion,
        'النبات بياخد ضوء الشمس والميه وثاني اكسيد الكربون عشان يعمل اكله السكر ويطلع اكسجين',
      );
      expect(result.score, greaterThanOrEqualTo(85));
      expect(result.masteryLevel, MasteryLevel.mastered);
      expect(result.missingPoints, isEmpty);
    });

    test('scores partial answer in 50-84 range with missing points listed', () {
      final result = ArabicNlpEngine.evaluate(
        bioQuestion,
        'النبات يمتص ضوء الشمس والماء ليصنع غذاءه',
      );
      expect(result.score, greaterThanOrEqualTo(45));
      expect(result.score, lessThan(90));
      expect(result.missingPoints, isNotEmpty);
    });

    test('scores unrelated answer as urgent (<50%)', () {
      final result = ArabicNlpEngine.evaluate(
        bioQuestion,
        'القاهرة عاصمة مصر وتقع على نهر النيل',
      );
      expect(result.score, lessThan(50));
      expect(result.masteryLevel, MasteryLevel.urgent);
    });

    test('scores empty answer as 0% urgent', () {
      final result = ArabicNlpEngine.evaluate(bioQuestion, '   ');
      expect(result.score, 0);
      expect(result.masteryLevel, MasteryLevel.urgent);
    });

    test('detects negation conflict and reduces score', () {
      final negResult = ArabicNlpEngine.evaluate(
        bioQuestion,
        'النبات لا يمتص ضوء الشمس ولا الماء ولا ينتج الغذاء او الاكسجين',
      );
      expect(negResult.negationWarning, isTrue);
      expect(negResult.score, lessThan(65));
    });
  });

  group('ImportExportService & TXT/Text parser', () {
    test('roundtrips shared bank code accurately', () {
      final bank = QuestionBank(
        id: 'b-test',
        title: 'اختبار العلوم',
        subject: 'العلوم',
        shareCode: 'BIO-999',
        isTeacherBank: true,
        createdAt: DateTime(2026, 1, 1),
      );
      const qs = [
        Question(
          id: 'q1',
          bankId: 'b-test',
          text: 'ما وظيفة النواة؟',
          modelAnswer: 'تتحكم في الخلية وتحتوي المادة الوراثية.',
          keyElements: ['مركز التحكم', 'المادة الوراثية'],
          unitTag: 'الخلية',
        ),
      ];
      final code = ImportExportService.encodeBankForShare(bank, qs);
      expect(code.startsWith(ImportExportService.bankPrefix), isTrue);
      final decoded = ImportExportService.decodeSharedBank(code);
      expect(decoded, isNotNull);
      expect(decoded!.bank.title, 'اختبار العلوم');
      expect(decoded.questions.length, 1);
      expect(decoded.questions.first.text, 'ما وظيفة النواة؟');
    });

    test('parses Arabic Q/A TXT with metadata tags and UTF-8 BOM', () {
      const txt = '\uFEFF# ملف تجريبي\n'
          'س: ما وظيفة القلب؟\n'
          'ج: يضخ الدم المحمل بالأكسجين والغذاء إلى جميع أنحاء الجسم.\n'
          'العناصر: ضخ الدم؛ الأكسجين والغذاء\n'
          'الوحدة: الجهاز الدوري\n'
          'الصعوبة: سهل\n'
          'شرح: القلب مثل المضخة التي توزع الدم.\n'
          '---\n'
          'س2: ما وحدة بناء الكائن الحي؟\n'
          'ج2: الخلية هي وحدة البناء والوظيفة\n'
          'في جميع الكائنات الحية.\n';
      final bytes = Uint8List.fromList(utf8.encode(txt));
      final qs = ImportExportService.parseTxtBytes(
        bytes,
        bankId: 'b1',
        defaultUnit: 'الأحياء',
      );
      expect(qs.length, 2);
      expect(qs[0].unitTag, 'الجهاز الدوري');
      expect(qs[0].difficulty, Difficulty.easy);
      expect(qs[0].keyElements, ['ضخ الدم', 'الأكسجين والغذاء']);
      expect(qs[0].simplifiedExplanation, 'القلب مثل المضخة التي توزع الدم.');
      expect(qs[1].unitTag, 'الأحياء');
      expect(qs[1].modelAnswer.contains('في جميع الكائنات الحية'), isTrue);
    });

    test('parses pipe-delimited single-line TXT format', () {
      const txt = '''
السؤال | الإجابة | العناصر | الصعوبة | الوحدة
ما وظيفة النواة؟ | تتحكم في الخلية وتحمل المادة الوراثية | التحكم؛ المادة الوراثية | متوسط | الخلية
ما هو مصدر الطاقة على الأرض؟ | الشمس هي المصدر الرئيسي للطاقة | الشمس؛ الطاقة | سهل | الطاقة
''';
      final qs = GeminiAiService.parseNotesLocally(
        bankId: 'b1',
        rawText: txt,
        defaultUnit: 'عام',
      );
      expect(qs.length, 2);
      expect(qs[0].unitTag, 'الخلية');
      expect(qs[1].difficulty, Difficulty.easy);
    });

    test('parses blank-line separated question/answer blocks', () {
      const txt = '''
ما أهمية الأكسجين للكائنات الحية؟
يساعد في عملية التنفس الخلوي وإنتاج الطاقة اللازمة للحياة.

لماذا تبدو أوراق النبات خضراء؟
بسبب وجود صبغة الكلوروفيل داخل البلاستيدات الخضراء.
''';
      final qs = GeminiAiService.parseNotesLocally(
        bankId: 'b1',
        rawText: txt,
        defaultUnit: 'العلوم',
      );
      expect(qs.length, 2);
      expect(qs.first.text, 'ما أهمية الأكسجين للكائنات الحية؟');
    });
  });
}
