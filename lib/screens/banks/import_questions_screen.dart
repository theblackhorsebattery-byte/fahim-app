import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/app_store.dart';
import '../../models/question.dart';
import '../../models/question_bank.dart';
import '../../services/gemini_ai_service.dart';
import '../../services/import_export_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/mastery_badge.dart';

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

  String get _resolvedDefaultUnit =>
      _unitCtrl.text.trim().isEmpty ? 'درس مستورد' : _unitCtrl.text.trim();

  Future<void> _pickTxtFile() async {
    setState(() {
      _loading = true;
      _statusMessage = 'جاري قراءة ملف TXT واستخراج الأسئلة...';
    });
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['txt'],
      );
      if (file == null) {
        setState(() {
          _loading = false;
          _statusMessage = '';
        });
        return;
      }
      final bytes = await file.readAsBytes();
      final parsed = ImportExportService.parseTxtBytes(
        bytes,
        bankId: widget.bank.id,
        defaultUnit: _resolvedDefaultUnit,
      );
      setState(() {
        _previewQuestions = parsed;
        _statusMessage = parsed.isEmpty
            ? 'لم يُعثر على أسئلة صالحة في ملف TXT. جرّب صيغة (س: ... / ج: ...) أو (السؤال | الإجابة).'
            : 'تم استخراج ${parsed.length} سؤالاً وإجابة من ملف ${file.name} دفعة واحدة!';
      });
    } catch (e) {
      setState(() {
        _statusMessage = 'تعذّر قراءة ملف TXT: $e';
      });
    } finally {
      setState(() => _loading = false);
    }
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
              defaultUnit: _resolvedDefaultUnit,
            )
          : ImportExportService.parseCsvBytes(
              bytes,
              bankId: widget.bank.id,
              defaultUnit: _resolvedDefaultUnit,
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
        defaultUnit: _resolvedDefaultUnit,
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
        const SnackBar(content: Text('الصق الأسئلة والملاحظات أو اختر ملف TXT أولاً.')),
      );
      return;
    }
    setState(() {
      _loading = true;
      _statusMessage = 'جاري تحليل النص واستخراج الأسئلة والإجابات...';
    });
    // Use deterministic instant parser first so structured Q/A blocks are never altered.
    var parsed = GeminiAiService.parseNotesLocally(
      bankId: widget.bank.id,
      rawText: text,
      defaultUnit: _resolvedDefaultUnit,
    );
    if (parsed.isEmpty && widget.store.profile.geminiApiKey.isNotEmpty) {
      parsed = await GeminiAiService.generateQuestionsFromNotes(
        bankId: widget.bank.id,
        notesText: text,
        defaultUnit: _resolvedDefaultUnit,
        apiKey: widget.store.profile.geminiApiKey,
      );
    }
    setState(() {
      _loading = false;
      _previewQuestions = parsed;
      _statusMessage = parsed.isEmpty
          ? 'لم نستطع استخراج أسئلة. جرّب صيغة (س: ... / ج: ...) أو (السؤال | الإجابة).'
          : 'تم استخراج ${parsed.length} سؤالاً بنجاح — راجعها ثم اضغط حفظ!';
    });
  }

  void _insertSampleTxt() {
    setState(() {
      _notesCtrl.text = ImportExportService.buildTxtTemplate();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم إدراج نموذج جاهز — اضغط «تحويل النص إلى أسئلة» لتجربته.'),
      ),
    );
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
          title: const Text('استيراد الأسئلة دفعة واحدة'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.description_rounded), text: 'ملف TXT / نص'),
              Tab(icon: Icon(Icons.table_chart_rounded), text: 'Excel / CSV'),
              Tab(icon: Icon(Icons.picture_as_pdf_rounded), text: 'PDF'),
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
                  // Tab 1: TXT file & direct paste (Default!)
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.bolt_rounded,
                                      color: AppColors.primary, size: 22),
                                  SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'أسرع طريقة: استيراد ملف TXT واحد',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'ضع كل الأسئلة بإجاباتها في ملف نصي واحد (.txt) بترميز UTF-8 بأي صيغة من التالية:\n'
                                '• س: نص السؤال  ثم  ج: الإجابة النموذجية\n'
                                '• سطر واحد: السؤال | الإجابة | العناصر | الصعوبة | الوحدة\n'
                                '• خيارات إضافية داخل كل سؤال: العناصر: ، الوحدة: ، الصعوبة: ، شرح:',
                                style: TextStyle(
                                  fontSize: 12.8,
                                  height: 1.55,
                                  color: isDark
                                      ? Colors.white70
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: _loading ? null : _pickTxtFile,
                                icon: const Icon(Icons.upload_file_rounded),
                                label: const Text('اختيار ملف TXT من الجهاز'),
                                style: ElevatedButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        Clipboard.setData(
                                          ClipboardData(
                                            text: ImportExportService
                                                .buildTxtTemplate(),
                                          ),
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'تم نسخ نموذج ملف TXT للحافظة!'),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.copy_rounded,
                                          size: 16),
                                      label: const Text('نسخ النموذج'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        SharePlus.instance.share(
                                          ShareParams(
                                            subject: 'نموذج أسئلة فَهيم TXT',
                                            text: ImportExportService
                                                .buildTxtTemplate(),
                                          ),
                                        );
                                      },
                                      icon: const Icon(Icons.share_rounded,
                                          size: 16),
                                      label: const Text('مشاركة نموذج'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _notesCtrl,
                        maxLines: 7,
                        textDirection: TextDirection.rtl,
                        decoration: const InputDecoration(
                          labelText: 'أو الصق محتوى الأسئلة والإجابات هنا مباشرة',
                          alignLabelWithHint: true,
                          hintText:
                              'س: ما وظيفة القلب؟\nج: يضخ الدم المحمل بالأكسجين والغذاء لجميع أنحاء الجسم.\n---\nس: ما وحدة بناء الكائن الحي؟\nج: الخلية.',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _loading ? null : _convertNotes,
                              icon: const Icon(Icons.auto_awesome_rounded),
                              label: const Text('تحويل النص إلى أسئلة'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.outlined(
                            tooltip: 'لصق من الحافظة',
                            onPressed: _loading
                                ? null
                                : () async {
                                    final data = await Clipboard.getData(
                                      Clipboard.kTextPlain,
                                    );
                                    final txt = data?.text?.trim() ?? '';
                                    if (!context.mounted) return;
                                    if (txt.isEmpty) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                          content:
                                              Text('الحافظة فارغة حالياً.'),
                                        ),
                                      );
                                      return;
                                    }
                                    setState(() => _notesCtrl.text = txt);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'تم لصق النص — اضغط «تحويل النص إلى أسئلة».',
                                        ),
                                      ),
                                    );
                                  },
                            icon: const Icon(Icons.content_paste_rounded),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton(
                            onPressed: _loading ? null : _insertSampleTxt,
                            child: const Text('مثال'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildStatusAndPreview(),
                    ],
                  ),

                  // Tab 2: Excel / CSV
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

                  // Tab 3: PDF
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
        if (_previewQuestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Text(
                  'معاينة الأسئلة الجاهزة للحفظ (${_previewQuestions.length}):',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() => _previewQuestions.clear()),
                  child: const Text('مسح الكل'),
                ),
              ],
            ),
          ),
        ..._previewQuestions.asMap().entries.map((entry) {
          final idx = entry.key;
          final q = entry.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DifficultyBadge(difficulty: q.difficulty),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                q.unitTag,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '• ${q.keyElements.length} عناصر',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${idx + 1}. ${q.text}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'الإجابة: ${q.modelAnswer}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.urgent, size: 20),
                    onPressed: () =>
                        setState(() => _previewQuestions.removeAt(idx)),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
