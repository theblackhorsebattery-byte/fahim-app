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

  group('ImportExportService & notes parser', () {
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

    test('parses Arabic Q/A notes locally', () {
      const notes = '''
س: ما هي وحدة بناء الكائن الحي؟
ج: الخلية هي وحدة البناء والوظيفة في جسم الكائن الحي.
س: ما هو الغاز اللازم للتنفس؟
ج: غاز الأكسجين ضروري لإنتاج الطاقة داخل الخلايا.
''';
      final qs = GeminiAiService.parseNotesLocally(
        bankId: 'b1',
        rawText: notes,
        defaultUnit: 'الأحياء',
      );
      expect(qs.length, 2);
      expect(qs.first.unitTag, 'الأحياء');
    });
  });
}
