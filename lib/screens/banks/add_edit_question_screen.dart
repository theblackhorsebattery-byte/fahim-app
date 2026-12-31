import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../data/app_store.dart';
import '../../models/question.dart';
import '../../services/arabic_nlp_engine.dart';
import '../../theme/app_theme.dart';

class AddEditQuestionScreen extends StatefulWidget {
  final AppStore store;
  final String bankId;
  final Question? existingQuestion;

  const AddEditQuestionScreen({
    super.key,
    required this.store,
    required this.bankId,
    this.existingQuestion,
  });

  @override
  State<AddEditQuestionScreen> createState() => _AddEditQuestionScreenState();
}

class _AddEditQuestionScreenState extends State<AddEditQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _questionCtrl;
  late TextEditingController _answerCtrl;
  late TextEditingController _unitCtrl;
  late TextEditingController _explainCtrl;
  late TextEditingController _keyInputCtrl;
  late Difficulty _difficulty;
  late List<String> _keyElements;

  bool get _isEditing => widget.existingQuestion != null;

  @override
  void initState() {
    super.initState();
    final q = widget.existingQuestion;
    _questionCtrl = TextEditingController(text: q?.text ?? '');
    _answerCtrl = TextEditingController(text: q?.modelAnswer ?? '');
    _unitCtrl = TextEditingController(text: q?.unitTag ?? 'الوحدة الأولى');
    _explainCtrl = TextEditingController(text: q?.simplifiedExplanation ?? '');
    _keyInputCtrl = TextEditingController();
    _difficulty = q?.difficulty ?? Difficulty.medium;
    _keyElements = List<String>.from(q?.keyElements ?? []);
  }

  @override
  void dispose() {
    _questionCtrl.dispose();
    _answerCtrl.dispose();
    _unitCtrl.dispose();
    _explainCtrl.dispose();
    _keyInputCtrl.dispose();
    super.dispose();
  }

  void _addKeyElement() {
    final text = _keyInputCtrl.text.trim();
    if (text.isEmpty) return;
    if (!_keyElements.contains(text)) {
      setState(() {
        _keyElements.add(text);
        _keyInputCtrl.clear();
      });
    }
  }

  void _autoExtractKeys() {
    final ans = _answerCtrl.text.trim();
    if (ans.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب الإجابة النموذجية أولاً لاستخراج العناصر.')),
      );
      return;
    }
    final extracted = ArabicNlpEngine.extractKeyElements(ans);
    setState(() {
      for (final e in extracted) {
        if (!_keyElements.contains(e)) _keyElements.add(e);
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final keys = _keyElements.isNotEmpty
        ? _keyElements
        : ArabicNlpEngine.extractKeyElements(_answerCtrl.text.trim());

    if (_isEditing) {
      final updated = widget.existingQuestion!.copyWith(
        text: _questionCtrl.text.trim(),
        modelAnswer: _answerCtrl.text.trim(),
        keyElements: keys,
        difficulty: _difficulty,
        unitTag: _unitCtrl.text.trim().isEmpty ? 'عام' : _unitCtrl.text.trim(),
        simplifiedExplanation: _explainCtrl.text.trim().isEmpty
            ? null
            : _explainCtrl.text.trim(),
      );
      await widget.store.updateQuestion(updated);
    } else {
      final q = Question(
        id: const Uuid().v4(),
        bankId: widget.bankId,
        text: _questionCtrl.text.trim(),
        modelAnswer: _answerCtrl.text.trim(),
        keyElements: keys,
        difficulty: _difficulty,
        unitTag: _unitCtrl.text.trim().isEmpty ? 'عام' : _unitCtrl.text.trim(),
        simplifiedExplanation: _explainCtrl.text.trim().isEmpty
            ? null
            : _explainCtrl.text.trim(),
      );
      await widget.store.addQuestion(q);
    }
    if (!mounted) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'تعديل السؤال' : 'إضافة سؤال جديد'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.urgent),
              onPressed: () async {
                await widget.store.deleteQuestion(widget.existingQuestion!.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _questionCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'نص السؤال *',
                hintText: 'اكتب سؤالاً يقيس الفهم والاستيعاب...',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'يرجى كتابة السؤال' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _answerCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'الإجابة النموذجية *',
                hintText: 'اكتب الإجابة الكاملة التي سيقارن بها المحرك الدلالي...',
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'يرجى كتابة الإجابة النموذجية'
                  : null,
            ),
            const SizedBox(height: 16),

            // Key elements section
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'العناصر الأساسية المطلوبة في الإجابة',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton.icon(
                  onPressed: _autoExtractKeys,
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 17),
                  label: const Text('استخراج تلقائي'),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _keyInputCtrl,
                    onSubmitted: (_) => _addKeyElement(),
                    decoration: const InputDecoration(
                      hintText: 'أضف عنصراً أو كلمة مفتاحية...',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _addKeyElement,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            if (_keyElements.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: _keyElements
                    .map(
                      (k) => InputChip(
                        label: Text(k),
                        onDeleted: () =>
                            setState(() => _keyElements.remove(k)),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _unitCtrl,
                    decoration: const InputDecoration(
                      labelText: 'الوحدة أو الدرس',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<Difficulty>(
                    initialValue: _difficulty,
                    decoration: const InputDecoration(labelText: 'مستوى الصعوبة'),
                    items: Difficulty.values
                        .map((d) => DropdownMenuItem(
                              value: d,
                              child: Text(d.arabicLabel),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _difficulty = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _explainCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'شرح مبسط يظهر عند المراجعة العاجلة (اختياري)',
                hintText: 'مثال أو تشبيه سهل لتثبيت المعلومة في ذهن الطالب...',
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.check_rounded),
              label: Text(_isEditing ? 'حفظ التعديلات' : 'إضافة السؤال للبنك'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
