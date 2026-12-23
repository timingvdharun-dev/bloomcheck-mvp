import 'package:flutter/foundation.dart';

import '../models/bloom_level.dart';
import '../models/question.dart';
import '../services/api_service.dart';
import '../services/demo_data.dart';

/// MVC Controller managing AI question enhancement state (target Bloom's level,
/// regeneration variants, loading indicator, and inline edits).
class EnhanceController extends ChangeNotifier {
  EnhanceController({ApiService? apiService})
      : _api = apiService ?? ApiService();

  final ApiService _api;

  Question? _question;
  String _subject = 'General';
  BloomLevel _targetLevel = BloomLevel.l4;
  EnhancementSuggestion? _suggestion;
  int _variant = 0;
  bool _isGenerating = false;
  bool _isEditing = false;
  String? _editedText;

  Question? get question => _question;
  BloomLevel get targetLevel => _targetLevel;
  EnhancementSuggestion? get suggestion => _suggestion;
  bool get isGenerating => _isGenerating;
  bool get isEditing => _isEditing;
  String get activeUpgradedText =>
      _editedText ?? _suggestion?.upgradedText ?? _question?.text ?? '';

  void startEnhancement(Question question, {required String subject}) {
    _question = question;
    _subject = subject;
    _targetLevel = question.recommendedLevel.rank > question.bloomLevel.rank
        ? question.recommendedLevel
        : BloomLevel.l4;
    _variant = 0;
    _isEditing = false;
    _editedText = null;
    _suggestion = null;
    generate();
  }

  void setTargetLevel(BloomLevel level) {
    if (_targetLevel == level) return;
    _targetLevel = level;
    _variant = 0;
    _isEditing = false;
    _editedText = null;
    generate();
  }

  void toggleEditMode() {
    _isEditing = !_isEditing;
    if (_isEditing) {
      _editedText = activeUpgradedText;
    }
    notifyListeners();
  }

  void updateEditedText(String value) {
    _editedText = value;
  }

  void regenerate() {
    _variant += 1;
    _isEditing = false;
    _editedText = null;
    generate();
  }

  Future<void> generate() async {
    final q = _question;
    if (q == null) return;

    _isGenerating = true;
    notifyListeners();

    try {
      _suggestion = await _api.enhanceQuestion(
        text: q.originalText,
        currentLevel: q.bloomLevel,
        targetLevel: _targetLevel,
        marks: q.marks,
        subject: _subject,
        variant: _variant,
      );
    } catch (_) {
      _suggestion = DemoData.localEnhance(
        text: q.originalText,
        currentLevel: q.bloomLevel,
        targetLevel: _targetLevel,
        marks: q.marks,
        variant: _variant,
      );
    } finally {
      _isGenerating = false;
      notifyListeners();
    }
  }
}
