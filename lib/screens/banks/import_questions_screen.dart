import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/app_store.dart';
import '../../models/question.dart';
import '../../models/question_bank.dart';
import '../../services/gemini_ai_service.dart';
import '../../services/import_export_service.dart';
import '../../theme/app_theme.dart';

class ImportQuestionsScreen extends StatefulWidget {
  final AppStore store;
  final QuestionBank bank;

  const ImportQuestionsScreen({
    super.key,
    required this.store,
    required this.bank,
  });

  @override
  State<ImportQuestionsScreen> createState() => _ImportQuestionsScreenState();
}

class _ImportQuestionsScreenState extends State<ImportQuestionsScreen> {
  final _notesCtrl = TextEditingController();
  final _unitCtrl = TextEditingController(text: 'درس مستورد');
  List<Question> _previewQuestions = [];
  bool _loading = false;
  String _statusMessage = '';

  @override
  void dispose() {
    _notesCtrl.dispose();
    _unitCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickSpreadsheet() async {
    setState(() {
      _loading = true;
      _statusMessage = '';
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'csv'],
      );
      if (file == null) {
        setState(() => _loading = false);
        return;
      }
      final bytes = await file.readAsBytes();
      final ext = (file.extension ?? '').toLowerCase();
      final parsed = ext == 'xlsx'
          ? ImportExportService.parseExcelBytes(
              bytes,
              bankId: widget.bank.id,
              defaultUnit: _unitCtrl.text.trim().isEmpty
                  ? 'مستورد من Excel'
                  : _unitCtrl.text.trim(),
            )
          : ImportExportService.parseCsvBytes(
              bytes,
              bankId: widget.bank.id,
              defaultUnit: _unitCtrl.text.trim().isEmpty
                  ? 'مستورد من CSV'
                  : _unitCtrl.text.trim(),
            );
      setState(() {
        _previewQuestions = parsed;
        _statusMessage = parsed.isEmpty
            ? 'لم يُعثر على أسئلة صالحة. تأكد أن العمود الأول للسؤال والثاني للإجابة.'
            : 'تم استخراج ${parsed.length} سؤالاً من ملف ${file.name}!';
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'حدث خطأ أثناء قراءة الملف: $e';
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _pickPdfFile() async {
    setState(() {
      _loading = true;
      _statusMessage = 'جاري استخراج النص وتحويله لأسئلة...';
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (file == null) {
        setState(() {
          _loading = false;
          _statusMessage = '';
        });
        return;
      }
      final bytes = await file.readAsBytes();
      final parsed = await ImportExportService.parsePdfBytes(
        bytes,
        bankId: widget.bank.id,
        defaultUnit: _unitCtrl.text.trim().isEmpty
            ? 'مستورد من PDF'
            : _unitCtrl.text.trim(),
        apiKey: widget.store.profile.geminiApiKey,
      );
      setState(() {
        _previewQuestions = parsed;
        _statusMessage = parsed.isEmpty
            ? 'لم يحتوي ملف PDF على نص قابل للاستخراج (قد يكون مصوراً).'
            : 'تم توليد ${parsed.length} سؤالاً من ملف ${file.name}!';
      });
    } catch (e) {
      setState(() => _statusMessage = 'تعذّر قراءة ملف PDF: $e');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _convertNotes() async {
    final text = _notesCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الصق ملاحظاتك الدراسية أولاً.')),
      );
      return;
    }
    setState(() {
      _loading = true;
      _statusMessage = widget.store.profile.geminiApiKey.isNotEmpty
          ? 'جاري التحويل الذكي عبر Gemini...'
          : 'جاري تحليل الملاحظات وتوليد الأسئلة محلياً...';
    });
    final parsed = await GeminiAiService.generateQuestionsFromNotes(
      bankId: widget.bank.id,
      notesText: text,
      defaultUnit: _unitCtrl.text.trim().isEmpty
          ? 'ملاحظات نصية'
          : _unitCtrl.text.trim(),
      apiKey: widget.store.profile.geminiApiKey,
    );
    setState(() {
      _loading = false;
      _previewQuestions = parsed;
      _statusMessage = parsed.isEmpty
          ? 'لم نستطع استخراج أسئلة. جرّب صيغة (س: ... / ج: ...) أو (المفهوم: التعريف).'
          : 'تم توليد ${parsed.length} سؤالاً بنجاح — راجعها ثم اضغط حفظ!';
    });
  }

  Future<void> _commitImported() async {
    if (_previewQuestions.isEmpty) return;
    await widget.store.addQuestionsBulk(_previewQuestions);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تمت إضافة ${_previewQuestions.length} سؤالاً إلى «${widget.bank.title}»!',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('استيراد الأسئلة بمرونة'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.table_chart_rounded), text: 'Excel / CSV'),
              Tab(icon: Icon(Icons.picture_as_pdf_rounded), text: 'PDF'),
              Tab(icon: Icon(Icons.notes_rounded), text: 'ملاحظات نصية'),
            ],
          ),
        ),
        bottomNavigationBar: _previewQuestions.isEmpty
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    onPressed: _commitImported,
                    icon: const Icon(Icons.playlist_add_check_rounded),
                    label: Text(
                      'حفظ (${_previewQuestions.length}) أسئلة في البنك',
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
              ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: TextField(
                controller: _unitCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم الوحدة / الدرس الافتراضي للأسئلة المستوردة',
                  prefixIcon: Icon(Icons.bookmark_outline_rounded),
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // Tab 1: Excel / CSV
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'ترتيب الأعمدة المطلوب في ملف Excel أو CSV:',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '1. السؤال\n2. الإجابة النموذجية\n3. العناصر الأساسية (اختياري - افصلها بـ «؛»)\n4. الصعوبة (سهل / متوسط / متقدم)\n5. الوحدة الدراسية (اختياري)',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: isDark
                                      ? Colors.white70
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: _loading ? null : _pickSpreadsheet,
                                icon: const Icon(Icons.upload_file_rounded),
                                label: const Text('اختيار ملف Excel أو CSV'),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () {
                                  SharePlus.instance.share(
                                    ShareParams(
                                      subject: 'قالب أسئلة فَهيم CSV',
                                      text: ImportExportService
                                          .buildCsvTemplate(),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.share_rounded, size: 17),
                                label: const Text('مشاركة نموذج قالب CSV'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildStatusAndPreview(),
                    ],
                  ),

                  // Tab 2: PDF
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'تحويل ملف PDF إلى أسئلة وإجابات',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 15),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'يستخرج التطبيق النص من ملف PDF ويحوّله تلقائياً إلى أسئلة وإجابات نموذجية وعناصر أساسية. عند إضافة مفتاح Gemini في الإعدادات تصبح الأسئلة أكثر عمقاً وتنظيماً.',
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: isDark
                                      ? Colors.white70
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: _loading ? null : _pickPdfFile,
                                icon: const Icon(Icons.picture_as_pdf_rounded),
                                label: const Text('اختيار ملف PDF'),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildStatusAndPreview(),
                    ],
                  ),

                  // Tab 3: Text Notes
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      TextField(
                        controller: _notesCtrl,
                        maxLines: 7,
                        decoration: const InputDecoration(
                          labelText: 'الصق ملاحظاتك أو ملخص الدرس هنا',
                          hintText:
                              'مثال:\nالبناء الضوئي: عملية يقوم فيها النبات بامتصاص ضوء الشمس والماء لإنتاج الغذاء والأكسجين.\nأو:\nس: ما وظيفة القلب؟\nج: يضخ الدم لجميع أنحاء الجسم.',
                        ),
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: _loading ? null : _convertNotes,
                        icon: const Icon(Icons.auto_awesome_rounded),
                        label: const Text('تحويل الملاحظات إلى أسئلة'),
                      ),
                      const SizedBox(height: 12),
                      _buildStatusAndPreview(),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusAndPreview() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_statusMessage.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _previewQuestions.isNotEmpty
                  ? AppColors.masteredBg
                  : AppColors.partialBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _statusMessage,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _previewQuestions.isNotEmpty
                    ? const Color(0xFF065F46)
                    : const Color(0xFF92400E),
              ),
            ),
          ),
        ..._previewQuestions.asMap().entries.map((entry) {
          final idx = entry.key;
          final q = entry.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text(
                '${idx + 1}. ${q.text}',
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                'الإجابة: ${q.modelAnswer}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.close_rounded, color: AppColors.urgent),
                onPressed: () =>
                    setState(() => _previewQuestions.removeAt(idx)),
              ),
            ),
          );
        }),
      ],
    );
  }
}
