import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/assessment_session.dart';
import '../models/evaluation_result.dart';
import '../models/question.dart';
import '../models/question_bank.dart';
import '../models/user_role.dart';
import '../services/import_export_service.dart';
import '../services/spaced_repetition.dart';
import 'sample_data.dart';

class AppStore extends ChangeNotifier {
  static const _kProfile = 'fahim_profile_v1';
  static const _kBanks = 'fahim_banks_v1';
  static const _kQuestions = 'fahim_questions_v1';
  static const _kSessions = 'fahim_sessions_v1';
  static const _uuid = Uuid();

  late SharedPreferences _prefs;
  bool _loaded = false;

  UserProfile _profile = const UserProfile(
    name: 'طالب مجتهد',
    role: UserRole.student,
    hasCompletedOnboarding: false,
  );
  List<QuestionBank> _banks = [];
  List<Question> _questions = [];
  List<AssessmentSession> _sessions = [];

  bool get isLoaded => _loaded;
  UserProfile get profile => _profile;
  List<QuestionBank> get banks => List.unmodifiable(_banks);
  List<Question> get questions => List.unmodifiable(_questions);
  List<AssessmentSession> get sessions => List.unmodifiable(_sessions);

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final profStr = _prefs.getString(_kProfile);
    if (profStr != null) {
      _profile = UserProfile.fromJson(
          jsonDecode(profStr) as Map<String, dynamic>);
    }

    final banksStr = _prefs.getString(_kBanks);
    final qsStr = _prefs.getString(_kQuestions);
    final sesStr = _prefs.getString(_kSessions);

    if (banksStr == null || qsStr == null) {
      _banks = SampleData.initialBanks();
      _questions = SampleData.initialQuestions();
      _sessions = SampleData.initialTeacherReports();
      await _persistAll();
    } else {
      _banks = (jsonDecode(banksStr) as List<dynamic>)
          .map((e) => QuestionBank.fromJson(e as Map<String, dynamic>))
          .toList();
      _questions = (jsonDecode(qsStr) as List<dynamic>)
          .map((e) => Question.fromJson(e as Map<String, dynamic>))
          .toList();
      _sessions = sesStr != null
          ? (jsonDecode(sesStr) as List<dynamic>)
              .map((e) => AssessmentSession.fromJson(e as Map<String, dynamic>))
              .toList()
          : [];
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persistAll() async {
    await _prefs.setString(_kProfile, jsonEncode(_profile.toJson()));
    await _prefs.setString(
        _kBanks, jsonEncode(_banks.map((b) => b.toJson()).toList()));
    await _prefs.setString(
        _kQuestions, jsonEncode(_questions.map((q) => q.toJson()).toList()));
    await _prefs.setString(
        _kSessions, jsonEncode(_sessions.map((s) => s.toJson()).toList()));
  }

  // Profile methods
  Future<void> updateProfile(UserProfile updated) async {
    _profile = updated;
    await _prefs.setString(_kProfile, jsonEncode(_profile.toJson()));
    notifyListeners();
  }

  Future<void> completeOnboarding({
    required String name,
    required UserRole role,
  }) async {
    _profile = _profile.copyWith(
      name: name.trim().isEmpty
          ? (role == UserRole.teacher ? 'أستاذ / معلم' : 'طالب')
          : name.trim(),
      role: role,
      hasCompletedOnboarding: true,
    );
    await _prefs.setString(_kProfile, jsonEncode(_profile.toJson()));
    notifyListeners();
  }

  // Bank queries
  List<Question> questionsForBank(String bankId) =>
      _questions.where((q) => q.bankId == bankId).toList();

  QuestionBank? bankById(String id) {
    for (final b in _banks) {
      if (b.id == id) return b;
    }
    return null;
  }

  List<Question> get urgentQuestions =>
      _questions.where((q) => q.masteryLevel == MasteryLevel.urgent).toList();

  List<Question> get partialQuestions =>
      _questions.where((q) => q.masteryLevel == MasteryLevel.partial).toList();

  List<Question> get masteredQuestions =>
      _questions.where((q) => q.masteryLevel == MasteryLevel.mastered).toList();

  List<Question> get unseenQuestions =>
      _questions.where((q) => q.masteryLevel == MasteryLevel.unseen).toList();

  double get overallMasteryPercent {
    final evaluated =
        _questions.where((q) => q.lastScore != null).toList();
    if (evaluated.isEmpty) return 0;
    final sum = evaluated.fold<double>(0, (acc, q) => acc + (q.lastScore ?? 0));
    return sum / evaluated.length;
  }

  double bankMasteryPercent(String bankId) {
    final evaluated = questionsForBank(bankId)
        .where((q) => q.lastScore != null)
        .toList();
    if (evaluated.isEmpty) return 0;
    return evaluated.fold<double>(0, (a, q) => a + (q.lastScore ?? 0)) /
        evaluated.length;
  }

  // Bank CRUD
  Future<QuestionBank> createBank({
    required String title,
    required String subject,
    String description = '',
    int colorValue = 0xFF0F766E,
    bool? isTeacherBank,
  }) async {
    final bank = QuestionBank(
      id: _uuid.v4(),
      title: title.trim(),
      subject: subject.trim().isEmpty ? 'عام' : subject.trim(),
      description: description.trim(),
      teacherName: _profile.role == UserRole.teacher
          ? _profile.name
          : 'مذاكرة ذاتية',
      shareCode: ImportExportService.generateShortCode(subject),
      isTeacherBank: isTeacherBank ?? (_profile.role == UserRole.teacher),
      colorValue: colorValue,
      createdAt: DateTime.now(),
    );
    _banks.insert(0, bank);
    await _persistAll();
    notifyListeners();
    return bank;
  }

  Future<void> deleteBank(String bankId) async {
    _banks.removeWhere((b) => b.id == bankId);
    _questions.removeWhere((q) => q.bankId == bankId);
    await _persistAll();
    notifyListeners();
  }

  /// Join a bank using either a full share code (FAHIM-BANK:...)
  /// OR a short demo code (e.g., BIO-402, PHY-218)
  Future<({QuestionBank? bank, String message})> joinBankByCode(
      String code) async {
    final cleaned = code.trim();
    if (cleaned.isEmpty) {
      return (bank: null, message: 'يرجى إدخال رمز البنك أولاً.');
    }

    // 1) Check full portable share code / JSON
    if (cleaned.startsWith(ImportExportService.bankPrefix) ||
        cleaned.startsWith('{')) {
      final decoded = ImportExportService.decodeSharedBank(cleaned);
      if (decoded != null) {
        _banks.insert(0, decoded.bank);
        _questions.addAll(decoded.questions);
        await _persistAll();
        notifyListeners();
        return (
          bank: decoded.bank,
          message:
              'تم الانضمام بنجاح إلى «${decoded.bank.title}» (${decoded.questions.length} سؤالاً).'
        );
      }
      return (
        bank: null,
        message: 'تعذّر قراءة رمز المشاركة. تأكد من نسخه كاملاً.'
      );
    }

    // 2) Match existing local short code
    final upper = cleaned.toUpperCase();
    for (final b in _banks) {
      if (b.shareCode.toUpperCase() == upper) {
        return (
          bank: b,
          message: 'تم العثور على بنك «${b.title}» بنجاح!'
        );
      }
    }

    return (
      bank: null,
      message:
          'لم يُعثر على بنك بهذا الرمز. جرّب أحد الرموز المتاحة (BIO-402) أو الصق رمز المشاركة الكامل (FAHIM-BANK:...).'
    );
  }

  // Question CRUD
  Future<void> addQuestion(Question question) async {
    _questions.insert(0, question);
    await _persistAll();
    notifyListeners();
  }

  Future<void> addQuestionsBulk(List<Question> newQuestions) async {
    if (newQuestions.isEmpty) return;
    _questions.insertAll(0, newQuestions);
    await _persistAll();
    notifyListeners();
  }

  Future<void> updateQuestion(Question updated) async {
    final idx = _questions.indexWhere((q) => q.id == updated.id);
    if (idx >= 0) {
      _questions[idx] = updated;
      await _persistAll();
      notifyListeners();
    }
  }

  Future<void> deleteQuestion(String questionId) async {
    _questions.removeWhere((q) => q.id == questionId);
    await _persistAll();
    notifyListeners();
  }

  Future<void> applyEvaluationToQuestion(
    String questionId,
    EvaluationResult result,
  ) async {
    final idx = _questions.indexWhere((q) => q.id == questionId);
    if (idx >= 0) {
      _questions[idx] = SpacedRepetitionService.updateQuestionAfterEvaluation(
        _questions[idx],
        result,
      );
      await _persistAll();
      notifyListeners();
    }
  }

  // Sessions & Reports
  Future<void> recordSession(AssessmentSession session) async {
    _sessions.insert(0, session);
    await _persistAll();
    notifyListeners();
  }

  Future<bool> importStudentReportCode(String code) async {
    final ses = ImportExportService.decodeStudentResult(code);
    if (ses == null) return false;
    _sessions.insert(0, ses);
    await _persistAll();
    notifyListeners();
    return true;
  }

  Future<void> resetDemoData() async {
    _banks = SampleData.initialBanks();
    _questions = SampleData.initialQuestions();
    _sessions = SampleData.initialTeacherReports();
    await _persistAll();
    notifyListeners();
  }
}
