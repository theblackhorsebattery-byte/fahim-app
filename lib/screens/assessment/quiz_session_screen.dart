import 'dart:async';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../data/app_store.dart';
import '../../models/assessment_session.dart';
import '../../models/question.dart';
import '../../models/user_role.dart';
import '../../services/gemini_ai_service.dart';
import '../../services/speech_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mastery_badge.dart';
import 'evaluation_feedback_sheet.dart';
import 'session_report_screen.dart';

class QuizSessionScreen extends StatefulWidget {
  final AppStore store;
  final String bankId;
  final String bankTitle;
  final String subject;
  final List<Question> questions;
  final bool isWeakRetry;

  const QuizSessionScreen({
    super.key,
    required this.store,
    required this.bankId,
    required this.bankTitle,
    required this.subject,
    required this.questions,
    this.isWeakRetry = false,
  });

  @override
  State<QuizSessionScreen> createState() => _QuizSessionScreenState();
}

class _QuizSessionScreenState extends State<QuizSessionScreen> {
  final TextEditingController _answerCtrl = TextEditingController();
  final SpeechService _speech = SpeechService();
  final List<AnswerAttempt> _attempts = [];

  int _currentIndex = 0;
  bool _isEvaluating = false;
  bool _isListening = false;
  bool _usedVoiceForCurrent = false;
  String _selectedDialect = 'ar_EG';
  String _voiceStatus = '';
  String _baseTextBeforeVoice = '';

  Timer? _timer;
  int _sessionSeconds = 0;
  int _questionStartSeconds = 0;

  @override
  void initState() {
    super.initState();
    _selectedDialect = widget.store.profile.defaultDialect;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _sessionSeconds++);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _speech.cancelListening();
    _answerCtrl.dispose();
    super.dispose();
  }

  Question get _currentQuestion => widget.questions[_currentIndex];

  Future<void> _toggleVoiceInput() async {
    if (_isListening) {
      await _speech.stopListening();
      setState(() {
        _isListening = false;
        _voiceStatus = 'تم إيقاف التسجيل — يمكنك مراجعة النص وتعديله قبل الإرسال.';
      });
      return;
    }

    _baseTextBeforeVoice = _answerCtrl.text.trim();
    setState(() {
      _voiceStatus = 'جاري تهيئة الميكروفون...';
    });

    final ok = await _speech.startListening(
      localeId: _selectedDialect,
      onResult: (words, isFinal) {
        if (!mounted) return;
        final combined = _baseTextBeforeVoice.isEmpty
            ? words
            : '$_baseTextBeforeVoice $words';
        setState(() {
          _answerCtrl.text = combined;
          _answerCtrl.selection = TextSelection.fromPosition(
            TextPosition(offset: _answerCtrl.text.length),
          );
          _usedVoiceForCurrent = true;
          if (isFinal) {
            _isListening = false;
            _voiceStatus = 'اكتمل التحويل الصوتي — راجع النص أو عدّله ثم أرسل.';
          }
        });
      },
      onStatus: (status) {
        if (!mounted) return;
        if (status == 'done' || status == 'notListening') {
          setState(() => _isListening = false);
        }
      },
      onError: (err) {
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _voiceStatus = 'تعذّر التقاط الصوت ($err). تأكد من إذن الميكروفون وخدمة التعرف الصوتي أو اكتب إجابتك.';
        });
      },
    );

    if (!mounted) return;
    if (ok) {
      setState(() {
        _isListening = true;
        _voiceStatus = 'استمع الآن... تحدّث بحرية بالفصحى أو لهجتك الدارجة';
      });
    } else {
      setState(() {
        _isListening = false;
        _voiceStatus =
            'خدمة تحويل الصوت لنص غير متاحة على هذا الجهاز أو تم رفض إذن الميكروفون. يمكنك الكتابة مباشرة.';
      });
    }
  }

  Future<void> _submitAnswer() async {
    if (_isListening) {
      await _speech.stopListening();
      if (!mounted) return;
      setState(() => _isListening = false);
    }

    final answerText = _answerCtrl.text.trim();
    if (answerText.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('اكتب إجابتك أو استخدم الميكروفون قبل الإرسال.'),
        ),
      );
      return;
    }

    setState(() => _isEvaluating = true);
    final q = _currentQuestion;
    final eval = await GeminiAiService.evaluateAnswer(
      question: q,
      studentAnswer: answerText,
      apiKey: widget.store.profile.geminiApiKey,
    );

    await widget.store.applyEvaluationToQuestion(q.id, eval);

    final timeSpent = (_sessionSeconds - _questionStartSeconds).clamp(1, 3600);
    _attempts.add(AnswerAttempt(
      questionId: q.id,
      questionText: q.text,
      unitTag: q.unitTag,
      modelAnswer: q.modelAnswer,
      studentAnswer: answerText,
      answeredByVoice: _usedVoiceForCurrent,
      timeSpentSeconds: timeSpent,
      evaluation: eval,
    ));

    if (!mounted) return;
    setState(() => _isEvaluating = false);

    final isLast = _currentIndex == widget.questions.length - 1;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => EvaluationFeedbackSheet(
        question: q,
        result: eval,
        isLastQuestion: isLast,
        onNext: () async {
          Navigator.pop(ctx);
          if (isLast) {
            await _finishSession();
          } else {
            setState(() {
              _currentIndex++;
              _answerCtrl.clear();
              _usedVoiceForCurrent = false;
              _voiceStatus = '';
              _questionStartSeconds = _sessionSeconds;
            });
          }
        },
      ),
    );
  }

  Future<void> _finishSession() async {
    _timer?.cancel();
    final total = _attempts.length;
    final overall = total == 0
        ? 0.0
        : _attempts.fold<double>(0, (acc, a) => acc + a.evaluation.score) /
            total;
    final mastered = _attempts
        .where((a) => a.evaluation.masteryLevel == MasteryLevel.mastered)
        .length;
    final partial = _attempts
        .where((a) => a.evaluation.masteryLevel == MasteryLevel.partial)
        .length;
    final urgent = _attempts
        .where((a) => a.evaluation.masteryLevel == MasteryLevel.urgent)
        .length;

    final unitMap = <String, List<double>>{};
    for (final a in _attempts) {
      unitMap.putIfAbsent(a.unitTag, () => []).add(a.evaluation.score);
    }
    final unitAvg = unitMap.map(
      (k, v) => MapEntry(k, v.reduce((a, b) => a + b) / v.length),
    );

    final session = AssessmentSession(
      id: const Uuid().v4(),
      bankId: widget.bankId,
      bankTitle: widget.bankTitle,
      subject: widget.subject,
      studentName: widget.store.profile.name,
      completedAt: DateTime.now(),
      totalDurationSeconds: _sessionSeconds.clamp(1, 36000),
      attempts: _attempts,
      overallScore: overall,
      masteredCount: mastered,
      partialCount: partial,
      urgentCount: urgent,
      unitAverages: unitAvg,
      isWeakRetry: widget.isWeakRetry,
    );

    await widget.store.recordSession(session);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => SessionReportScreen(
          store: widget.store,
          session: session,
          originalQuestions: widget.questions,
        ),
      ),
    );
  }

  String _formatTimer(int secs) {
    final m = (secs ~/ 60).toString().padLeft(2, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final q = _currentQuestion;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = (_currentIndex + 1) / widget.questions.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'سؤال ${_currentIndex + 1} من ${widget.questions.length}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(left: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer_outlined,
                    size: 15, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  _formatTimer(_sessionSeconds),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 5,
            backgroundColor:
                isDark ? Colors.white12 : const Color(0xFFE2E8F0),
            color: AppColors.primary,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              children: [
                // Question Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.secondary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                q.unitTag,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            DifficultyBadge(difficulty: q.difficulty),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          q.text,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'تلميح للإجابة الكاملة: اذكر الفكرة الأساسية وما يتعلق بها من عناصر (${q.keyElements.length} عناصر مقترحة).',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? Colors.white54
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Voice Dialect + Recorder Bar
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.record_voice_over_rounded,
                                size: 19, color: AppColors.primary),
                            const SizedBox(width: 6),
                            const Text(
                              'الإجابة الصوتية:',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            DropdownButton<String>(
                              value: kArabicDialects
                                      .any((d) => d.localeId == _selectedDialect)
                                  ? _selectedDialect
                                  : 'ar_EG',
                              underline: const SizedBox.shrink(),
                              style: TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppColors.primaryLight
                                    : AppColors.primary,
                              ),
                              items: kArabicDialects
                                  .map((d) => DropdownMenuItem(
                                        value: d.localeId,
                                        child: Text(d.label),
                                      ))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedDialect = v);
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _toggleVoiceInput,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _isListening
                                      ? AppColors.urgent
                                      : AppColors.secondary,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                ),
                                icon: Icon(_isListening
                                    ? Icons.stop_circle_rounded
                                    : Icons.mic_rounded),
                                label: Text(_isListening
                                    ? 'إيقاف التسجيل الآن'
                                    : 'تحدّث لإدخال إجابتك'),
                              ),
                            ),
                            if (_answerCtrl.text.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              IconButton.outlined(
                                tooltip: 'مسح النص',
                                onPressed: () => setState(() {
                                  _answerCtrl.clear();
                                  _usedVoiceForCurrent = false;
                                }),
                                icon: const Icon(Icons.clear_rounded),
                              ),
                            ],
                          ],
                        ),
                        if (_voiceStatus.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            _voiceStatus,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _isListening
                                  ? AppColors.urgent
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Text Answer Editor
                TextField(
                  controller: _answerCtrl,
                  maxLines: 6,
                  minLines: 4,
                  onChanged: (_) => setState(() {}),
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontSize: 15, height: 1.5),
                  decoration: InputDecoration(
                    labelText: 'إجابتك (يمكنك الكتابة أو تعديل النص المحوّل صوتياً)',
                    alignLabelWithHint: true,
                    hintText: 'اشرح فهمك بأسلوبك الخاص — التطبيق يقيّم المعنى لا الحفظ الحرفي...',
                    helperText:
                        '${_answerCtrl.text.trim().isEmpty ? 0 : _answerCtrl.text.trim().split(RegExp(r'\s+')).length} كلمة',
                  ),
                ),
              ],
            ),
          ),

          // Submit Bar
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : Colors.white,
                border: Border(
                  top: BorderSide(
                    color:
                        isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isEvaluating ? null : _submitAnswer,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  icon: _isEvaluating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.auto_awesome_rounded),
                  label: Text(
                    _isEvaluating
                        ? 'جاري التقييم الدلالي لإجابتك...'
                        : 'إرسال وتقييم الفهم',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
