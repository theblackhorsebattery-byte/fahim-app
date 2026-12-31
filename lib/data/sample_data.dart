import '../models/assessment_session.dart';
import '../models/evaluation_result.dart';
import '../models/question.dart';
import '../models/question_bank.dart';

class SampleData {
  static List<QuestionBank> initialBanks() {
    final now = DateTime.now();
    return [
      QuestionBank(
        id: 'bank-bio-1',
        title: 'العلوم والأحياء — وحدة النبات والخلية',
        subject: 'العلوم',
        description: 'مفاهيم أساسية في البناء الضوئي، التنفس الخلوي، وتركيب الخلية.',
        teacherName: 'أ. محمود عبد الرحمن',
        shareCode: 'BIO-402',
        isTeacherBank: true,
        colorValue: 0xFF0F766E,
        createdAt: now.subtract(const Duration(days: 5)),
      ),
      QuestionBank(
        id: 'bank-phy-1',
        title: 'الفيزياء — القوى والحركة والطاقة',
        subject: 'الفيزياء',
        description: 'قوانين نيوتن، الجاذبية الأرضية، وتحولات الطاقة.',
        teacherName: 'أ. سارة المنشاوي',
        shareCode: 'PHY-218',
        isTeacherBank: true,
        colorValue: 0xFF4338CA,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
      QuestionBank(
        id: 'bank-his-1',
        title: 'التاريخ — الحركة الوطنية الحديثة',
        subject: 'التاريخ',
        description: 'أسباب ونتائج الثورات الحديثة وتطور الدولة.',
        teacherName: 'أ. خالد الشريف',
        shareCode: 'HIS-105',
        isTeacherBank: true,
        colorValue: 0xFFB45309,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      QuestionBank(
        id: 'bank-ar-1',
        title: 'اللغة العربية — النحو والبلاغة',
        subject: 'اللغة العربية',
        description: 'أسئلة مراجعة ذاتية في الجملة الاسمية والفعلية والتشبيه.',
        teacherName: 'مذاكرة ذاتية',
        shareCode: 'ARB-771',
        isTeacherBank: false,
        colorValue: 0xFF0369A1,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }

  static List<Question> initialQuestions() {
    final now = DateTime.now();
    return [
      // Biology
      Question(
        id: 'q-bio-1',
        bankId: 'bank-bio-1',
        unitTag: 'البناء الضوئي',
        difficulty: Difficulty.easy,
        text: 'ما المقصود بعملية البناء الضوئي في النبات، وما أهم نواتجها؟',
        modelAnswer:
            'هي عملية حيوية يقوم فيها النبات بامتصاص ضوء الشمس والماء وثاني أكسيد الكربون لتصنيع الغذاء (السكر/الجلوكوز) وإنتاج غاز الأكسجين.',
        keyElements: [
          'امتصاص ضوء الشمس',
          'الماء وثاني أكسيد الكربون',
          'إنتاج الغذاء أو السكر',
          'إطلاق غاز الأكسجين',
        ],
        simplifiedExplanation:
            'النبات يطبخ أكله بنفسه! يأخذ ضوء الشمس + الماء + ثاني أكسيد الكربون، وينتج غذاءه (السكر) ويطلق لنا الأكسجين.',
        lastScore: 92,
        masteryLevel: MasteryLevel.mastered,
        lastReviewedAt: now.subtract(const Duration(hours: 12)),
        nextReviewAt: now.add(const Duration(days: 6)),
        attemptCount: 2,
        intervalDays: 7,
      ),
      Question(
        id: 'q-bio-2',
        bankId: 'bank-bio-1',
        unitTag: 'تركيب الخلية',
        difficulty: Difficulty.medium,
        text: 'ما وظيفة النواة والغشاء البلازمي داخل الخلية؟',
        modelAnswer:
            'النواة هي مركز التحكم في الخلية وتحتوي على المادة الوراثية، بينما يحيط الغشاء البلازمي بالخلية لحمايتها وتنظيم مرور المواد من وإلى داخلها.',
        keyElements: [
          'النواة مركز التحكم',
          'احتواء المادة الوراثية',
          'الغشاء يحمي الخلية',
          'تنظيم مرور المواد',
        ],
        simplifiedExplanation:
            'تخيل الخلية كمدينة: النواة هي مجلس الإدارة الذي يتحكم بكل شيء، والغشاء البلازمي هو البوابة التي تنظم من يدخل ومن يخرج.',
        lastScore: 65,
        masteryLevel: MasteryLevel.partial,
        lastReviewedAt: now.subtract(const Duration(hours: 8)),
        nextReviewAt: now.add(const Duration(hours: 12)),
        attemptCount: 1,
        intervalDays: 1,
        lastMissingPoints: ['تنظيم مرور المواد'],
      ),
      Question(
        id: 'q-bio-3',
        bankId: 'bank-bio-1',
        unitTag: 'التنفس الخلوي',
        difficulty: Difficulty.hard,
        text: 'وضح الفرق الأساسي بين البناء الضوئي والتنفس الخلوي من حيث الطاقة والغازات.',
        modelAnswer:
            'البناء الضوئي يخزن الطاقة الضوئية داخل الغذاء ويمتص ثاني أكسيد الكربون ويطلق الأكسجين، أما التنفس الخلوي فيكسر الغذاء لإطلاق الطاقة ويمتص الأكسجين ويطلق ثاني أكسيد الكربون.',
        keyElements: [
          'البناء الضوئي يخزن الطاقة',
          'التنفس الخلوي يطلق الطاقة',
          'تبادل الأكسجين وثاني أكسيد الكربون',
        ],
        simplifiedExplanation:
            'العمليتان عكس بعضهما: البناء الضوئي يخزن الطاقة ويخرج أكسجين، بينما التنفس الخلوي يستهلك الأكسجين لتكسير الغذاء واستخراج الطاقة.',
        lastScore: 38,
        masteryLevel: MasteryLevel.urgent,
        lastReviewedAt: now.subtract(const Duration(hours: 4)),
        nextReviewAt: now,
        attemptCount: 1,
        intervalDays: 0,
        lastMissingPoints: ['البناء الضوئي يخزن الطاقة', 'تبادل الأكسجين وثاني أكسيد الكربون'],
      ),
      Question(
        id: 'q-bio-4',
        bankId: 'bank-bio-1',
        unitTag: 'البناء الضوئي',
        difficulty: Difficulty.easy,
        text: 'لماذا تبدو أوراق معظم النباتات باللون الأخضر؟',
        modelAnswer:
            'بسبب وجود صبغة الكلوروفيل (اليخضور) داخل البلاستيدات الخضراء، وهي الصبغة المسؤولة عن امتصاص الطاقة الضوئية.',
        keyElements: [
          'صبغة الكلوروفيل',
          'البلاستيدات الخضراء',
          'امتصاص ضوء الشمس',
        ],
        simplifiedExplanation:
            'اللون الأخضر مصدره مادة الكلوروفيل الموجودة داخل الأوراق، وهي التي تلتقط ضوء الشمس.',
      ),

      // Physics
      Question(
        id: 'q-phy-1',
        bankId: 'bank-phy-1',
        unitTag: 'قوانين نيوتن',
        difficulty: Difficulty.medium,
        text: 'اشرح قانون نيوتن الأول للحركة (القصور الذاتي) بمثال مبسط.',
        modelAnswer:
            'يبقى الجسم الساكن ساكناً والجسم المتحرك متحركاً بسرعة ثابتة ما لم تؤثر عليه قوة خارجية تغير من حالته، مثل اندفاع الركاب للأمام عند توقف السيارة فجأة.',
        keyElements: [
          'الجسم الساكن يبقى ساكناً',
          'المتحرك يستمر في حركته',
          'وجود قوة خارجية',
          'مثال السيارة أو الركاب',
        ],
        simplifiedExplanation:
            'الأجسام «كسولة» لا تغير حالتها وحدها؛ لو السيارة وقفت فجأة جسمك يكمل للأمام بسبب القصور الذاتي.',
      ),
      Question(
        id: 'q-phy-2',
        bankId: 'bank-phy-1',
        unitTag: 'الجاذبية',
        difficulty: Difficulty.easy,
        text: 'ما العوامل التي تعتمد عليها قوة الجاذبية بين جسمين؟',
        modelAnswer:
            'تعتمد قوة الجاذبية على كتلة الجسمين طردياً (كلما زادت الكتلة زادت الجاذبية) والمسافة بينهما عكسياً (كلما زادت المسافة قلت الجاذبية).',
        keyElements: [
          'الكتلة علاقة طردية',
          'المسافة علاقة عكسية',
        ],
        simplifiedExplanation:
            'كلما كان الجسم أثقل كانت جاذبيته أكبر، وكلما ابتعدت عنه ضعفت الجاذبية.',
      ),
      Question(
        id: 'q-phy-3',
        bankId: 'bank-phy-1',
        unitTag: 'الطاقة',
        difficulty: Difficulty.medium,
        text: 'نص قانون بقاء الطاقة وماذا يعني في حياتنا اليومية؟',
        modelAnswer:
            'الطاقة لا تفنى ولا تستحدث من العدم ولكن تتحول من صورة إلى أخرى، مثل تحول الطاقة الكهربائية إلى ضوئية وحرارية في المصباح.',
        keyElements: [
          'لا تفنى ولا تستحدث',
          'تتحول من صورة لأخرى',
          'مثال تحول الطاقة',
        ],
        simplifiedExplanation:
            'الطاقة لا تختفي أبداً، بل تغير شكلها فقط: الكهرباء في المروحة تتحول لحركة، وفي المصباح تتحول لضوء وحرارة.',
      ),

      // History
      Question(
        id: 'q-his-1',
        bankId: 'bank-his-1',
        unitTag: 'عوامل قيام الثورات',
        difficulty: Difficulty.medium,
        text: 'اذكر أبرز الأسباب الاقتصادية والاجتماعية التي تدفع الشعوب لقيام الثورات.',
        modelAnswer:
            'تدهور الأحوال الاقتصادية وارتفاع الأسعار وانتشار الظلم والفساد وغياب العدالة الاجتماعية وسوء توزيع الثروة.',
        keyElements: [
          'تدهور الاقتصاد أو ارتفاع الأسعار',
          'انتشار الظلم والفساد',
          'غياب العدالة الاجتماعية',
        ],
        simplifiedExplanation:
            'عندما يزداد الفقر والغلاء ويشعر الناس بالظلم وغياب المساواة تتراكم الأسباب لحدوث تغيير جذري.',
      ),
      Question(
        id: 'q-his-2',
        bankId: 'bank-his-1',
        unitTag: 'الاستقلال الوطني',
        difficulty: Difficulty.easy,
        text: 'ما الفرق بين الاستقلال السياسي والاستقلال الاقتصادي للدولة؟',
        modelAnswer:
            'الاستقلال السياسي يعني سيادة الدولة وحرية قرارها دون احتلال خارجي، أما الاستقلال الاقتصادي فيعني الاعتماد على الموارد الوطنية وتقليل التبعية للخارج.',
        keyElements: [
          'سيادة الدولة وحرية القرار',
          'انتهاء الاحتلال أو السيطرة',
          'الاعتماد على الموارد الوطنية',
        ],
        simplifiedExplanation:
            'السياسي يعني أن تحكم الدولة نفسها بنفسها، والاقتصادي يعني أن تعتمد على إنتاجها وثرواتها.',
      ),

      // Arabic
      Question(
        id: 'q-ar-1',
        bankId: 'bank-ar-1',
        unitTag: 'الجملة الاسمية',
        difficulty: Difficulty.easy,
        text: 'ما ركنا الجملة الاسمية وما حالتهما الإعرابية الأساسية؟',
        modelAnswer:
            'تتكون الجملة الاسمية من المبتدأ والخبر، وكلاهما مرفوع، حيث يبدأ المبتدأ الجملة ويكمل الخبر المعنى.',
        keyElements: [
          'المبتدأ',
          'الخبر',
          'الحكم الإعرابي مرفوع',
        ],
        simplifiedExplanation:
            'الجملة الاسمية فيها ركنان: المبتدأ (من نتحدث عنه) والخبر (ما نقوله عنه)، وكلاهما مرفوع.',
      ),
      Question(
        id: 'q-ar-2',
        bankId: 'bank-ar-1',
        unitTag: 'البلاغة والتشبيه',
        difficulty: Difficulty.medium,
        text: 'اذكر أركان التشبيه التام مع توضيح وظيفة أداة التشبيه.',
        modelAnswer:
            'أركان التشبيه التام أربعة: المشبه والمشبه به وأداة التشبيه ووجه الشبه، وأداة التشبيه تربط بين المشبه والمشبه به لإظهار المماثلة.',
        keyElements: [
          'المشبه',
          'المشبه به',
          'أداة التشبيه',
          'وجه الشبه',
        ],
        simplifiedExplanation:
            'مثل «الجندي كالأسد في الشجاعة»: الجندي (مشبه)، كـ (أداة)، الأسد (مشبه به)، الشجاعة (وجه الشبه).',
      ),
    ];
  }

  static List<AssessmentSession> initialTeacherReports() {
    final now = DateTime.now();
    return [
      AssessmentSession(
        id: 'rep-1',
        bankId: 'bank-bio-1',
        bankTitle: 'العلوم والأحياء — وحدة النبات والخلية',
        subject: 'العلوم',
        studentName: 'أحمد حسن',
        completedAt: now.subtract(const Duration(hours: 6)),
        totalDurationSeconds: 185,
        overallScore: 88,
        masteredCount: 3,
        partialCount: 1,
        urgentCount: 0,
        unitAverages: {
          'البناء الضوئي': 94,
          'تركيب الخلية': 86,
          'التنفس الخلوي': 78,
        },
        attempts: [
          const AnswerAttempt(
            questionId: 'q-bio-1',
            questionText: 'ما المقصود بعملية البناء الضوئي في النبات، وما أهم نواتجها؟',
            unitTag: 'البناء الضوئي',
            modelAnswer: 'امتصاص الضوء والماء وثاني أكسيد الكربون لتصنيع الغذاء وإطلاق الأكسجين.',
            studentAnswer: 'النبات بيمتص ضوء الشمس والميه وثاني أكسيد الكربون عشان يعمل أكله ويطلع أكسجين.',
            answeredByVoice: true,
            timeSpentSeconds: 42,
            evaluation: EvaluationResult(
              score: 94,
              masteryLevel: MasteryLevel.mastered,
              matchedPoints: ['امتصاص ضوء الشمس', 'الماء وثاني أكسيد الكربون', 'إنتاج الغذاء', 'إطلاق الأكسجين'],
              missingPoints: [],
              feedback: 'إجابة صوتية ممتازة ودقيقة دلالياً!',
              simplifiedExplanation: '',
              engineUsed: 'offline_semantic',
            ),
          ),
        ],
      ),
      AssessmentSession(
        id: 'rep-2',
        bankId: 'bank-bio-1',
        bankTitle: 'العلوم والأحياء — وحدة النبات والخلية',
        subject: 'العلوم',
        studentName: 'مريم طارق',
        completedAt: now.subtract(const Duration(days: 1, hours: 2)),
        totalDurationSeconds: 240,
        overallScore: 61,
        masteredCount: 1,
        partialCount: 2,
        urgentCount: 1,
        unitAverages: {
          'البناء الضوئي': 82,
          'تركيب الخلية': 58,
          'التنفس الخلوي': 43,
        },
        attempts: const [],
      ),
      AssessmentSession(
        id: 'rep-3',
        bankId: 'bank-phy-1',
        bankTitle: 'الفيزياء — القوى والحركة والطاقة',
        subject: 'الفيزياء',
        studentName: 'عمر ياسر',
        completedAt: now.subtract(const Duration(days: 1, hours: 9)),
        totalDurationSeconds: 210,
        overallScore: 76,
        masteredCount: 1,
        partialCount: 2,
        urgentCount: 0,
        unitAverages: {
          'قوانين نيوتن': 85,
          'الجاذبية': 72,
          'الطاقة': 70,
        },
        attempts: const [],
      ),
    ];
  }
}
