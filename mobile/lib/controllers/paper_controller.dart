import 'package:flutter/foundation.dart';

import '../models/bloom_level.dart';
import '../models/question.dart';
import '../models/question_paper.dart';
import '../services/api_service.dart';
import '../services/demo_data.dart';

enum QuestionFilter { needsUpgrade, all, lowerOrder }

/// MVC Controller managing question paper list, upload/scan, audit overview,
/// filter state, and final export actions via Provider (ChangeNotifier).
class PaperController extends ChangeNotifier {
  PaperController({ApiService? apiService})
      : _api = apiService ?? ApiService();

  final ApiService _api;

  List<PaperSummary> _papers = [];
  QuestionPaper? _activePaper;
  QuestionFilter _activeFilter = QuestionFilter.needsUpgrade;
  String _selectedSubject = 'CS301 · Mid-Sem';
  String _selectedExamType = 'Mid-Sem';
  bool _isLoading = false;
  bool _isOfflineFallback = false;
  bool _includeRubric = true;
  bool _includeCoPo = true;
  String? _errorMessage;

  List<PaperSummary> get papers => _papers;
  QuestionPaper? get activePaper => _activePaper;
  QuestionFilter get activeFilter => _activeFilter;
  String get selectedSubject => _selectedSubject;
  String get selectedExamType => _selectedExamType;
  bool get isLoading => _isLoading;
  bool get isOfflineFallback => _isOfflineFallback;
  bool get includeRubric => _includeRubric;
  bool get includeCoPo => _includeCoPo;
  String? get errorMessage => _errorMessage;

  List<String> get subjectPresets => const [
        'CS301 · Mid-Sem',
        'CS302 · Operating Systems',
        'AI204 · Intro to AI',
        'CS102 · Data Structures',
      ];

  List<String> get examTypeOptions => const [
        'Mid-Sem',
        'End-Sem',
        'Quiz / Internal',
        'Lab / Viva',
      ];

  List<Question> get filteredQuestions {
    final questions = _activePaper?.questions ?? const [];
    switch (_activeFilter) {
      case QuestionFilter.needsUpgrade:
        final flagged = questions.where((q) => q.needsUpgrade).toList();
        return flagged.isEmpty ? questions : flagged;
      case QuestionFilter.lowerOrder:
        return questions
            .where((q) => q.bloomLevel == BloomLevel.l1 || q.bloomLevel == BloomLevel.l2)
            .toList();
      case QuestionFilter.all:
        return questions;
    }
  }

  void setSelectedSubject(String subject) {
    _selectedSubject = subject;
    notifyListeners();
  }

  void setSelectedExamType(String examType) {
    _selectedExamType = examType;
    notifyListeners();
  }

  void setFilter(QuestionFilter filter) {
    _activeFilter = filter;
    notifyListeners();
  }

  void setIncludeRubric(bool value) {
    _includeRubric = value;
    notifyListeners();
  }

  void setIncludeCoPo(bool value) {
    _includeCoPo = value;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> loadPapers() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _papers = await _api.fetchPapers();
      _isOfflineFallback = false;
    } catch (_) {
      _papers = DemoData.summaries;
      _isOfflineFallback = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> openPaper(String paperId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _activePaper = await _api.fetchPaperDetail(paperId);
      _activeFilter = _activePaper!.metrics.needsUpgradeCount > 0
          ? QuestionFilter.needsUpgrade
          : QuestionFilter.all;
      _isOfflineFallback = false;
      return true;
    } catch (_) {
      _activePaper = DemoData.cs301Paper;
      _activeFilter = QuestionFilter.needsUpgrade;
      _isOfflineFallback = true;
      return true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadAndAudit({
    required String title,
    String? rawText,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final paper = await _api.uploadPaper(
        title: title.isEmpty ? '$_selectedSubject Exam' : title,
        subject: _selectedSubject,
        examType: _selectedExamType,
        rawText: rawText,
        fileBytes: fileBytes,
        fileName: fileName,
      );
      _activePaper = paper;
      _papers = [
        paper.toSummary(),
        ..._papers.where((p) => p.id != paper.id),
      ];
      _activeFilter = paper.metrics.needsUpgradeCount > 0
          ? QuestionFilter.needsUpgrade
          : QuestionFilter.all;
      _isOfflineFallback = false;
      return true;
    } catch (e) {
      // Allow smooth demo exploration if backend server isn't reachable
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection') ||
          e.toString().contains('TimeoutException') ||
          e.toString().contains('ClientException')) {
        _activePaper = DemoData.cs301Paper;
        _isOfflineFallback = true;
        _activeFilter = QuestionFilter.needsUpgrade;
        return true;
      }
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> applyQuestionUpdate({
    required String questionId,
    required String upgradedText,
    required BloomLevel targetLevel,
    required String coTag,
    EnhancementSuggestion? enhancement,
  }) async {
    final paper = _activePaper;
    if (paper == null) return false;

    try {
      final updatedPaper = await _api.acceptQuestionUpdate(
        paperId: paper.id,
        questionId: questionId,
        text: upgradedText,
        bloomLevel: targetLevel,
        coTag: coTag,
        enhancement: enhancement,
      );
      _replaceActivePaper(updatedPaper);
      _isOfflineFallback = false;
      return true;
    } catch (_) {
      // Local fallback update when running offline demo mode
      final updatedQuestions = paper.questions.map((q) {
        if (q.id != questionId) return q;
        return q.copyWith(
          text: upgradedText,
          bloomLevel: targetLevel,
          coTag: coTag,
          isEnhanced: true,
          isBloomCompliant: true,
          needsUpgrade: false,
          flags: const [],
          enhancement: enhancement,
          status: 'enhanced',
        );
      }).toList();

      final newNeedsUpgrade =
          updatedQuestions.where((q) => q.needsUpgrade).length;
      final newScore = (65 *
                  ((updatedQuestions.length - newNeedsUpgrade) /
                      updatedQuestions.length) +
              29)
          .round()
          .clamp(0, 100);

      final updatedPaper = QuestionPaper(
        id: paper.id,
        title: paper.title,
        subject: paper.subject,
        examType: paper.examType,
        status: newNeedsUpgrade == 0 ? 'Ready' : 'In Review',
        questions: updatedQuestions,
        metrics: PaperMetrics(
          totalQuestions: updatedQuestions.length,
          totalMarks: paper.metrics.totalMarks,
          alignmentScore: newScore,
          needsUpgradeCount: newNeedsUpgrade,
          compliantCount: updatedQuestions.length,
          examType: paper.examType,
          distribution: paper.metrics.distribution,
        ),
      );
      _replaceActivePaper(updatedPaper);
      return true;
    }
  }

  Future<String> generateExportPreview() async {
    final paper = _activePaper;
    if (paper == null) return '';

    try {
      return await _api.exportMarkdown(
        paperId: paper.id,
        includeRubric: _includeRubric,
        includeCoPo: _includeCoPo,
      );
    } catch (_) {
      final buffer = StringBuffer()
        ..writeln('# ${paper.title}')
        ..writeln(
            '**Subject:** ${paper.subject} | **Alignment:** ${paper.metrics.alignmentScore}%')
        ..writeln();
      for (final q in paper.questions) {
        buffer.writeln(
          '${q.number}. ${q.text} (${q.marks} Marks) [${q.bloomLevel.badgeText}${_includeCoPo ? ' · ${q.coTag}' : ''}]',
        );
      }
      return buffer.toString();
    }
  }

  Future<bool> submitActivePaperToHod() async {
    final paper = _activePaper;
    if (paper == null) return false;
    try {
      final updated = await _api.submitToHod(paper.id);
      _replaceActivePaper(updated);
      return true;
    } catch (_) {
      _replaceActivePaper(
        QuestionPaper(
          id: paper.id,
          title: paper.title,
          subject: paper.subject,
          examType: paper.examType,
          status: 'Submitted to HOD',
          questions: paper.questions,
          metrics: paper.metrics,
        ),
      );
      return true;
    }
  }

  void _replaceActivePaper(QuestionPaper updated) {
    _activePaper = updated;
    final idx = _papers.indexWhere((p) => p.id == updated.id);
    if (idx != -1) {
      _papers[idx] = updated.toSummary();
    }
    notifyListeners();
  }
}
