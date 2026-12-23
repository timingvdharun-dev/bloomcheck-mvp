import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../models/bloom_level.dart';
import '../models/question.dart';
import '../models/question_paper.dart';
import 'auth_service.dart';

/// HTTP client service communicating with the BloomCheck Node/Express backend.
/// Automatically attaches the Firebase ID token when signed in.
class ApiService {
  ApiService({http.Client? client, String? baseUrl, AuthService? authService})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl,
        _authService = authService ?? AuthService();

  final http.Client _client;
  final String _baseUrl;
  final AuthService _authService;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$_baseUrl$path').replace(queryParameters: query);

  Future<Map<String, String>> _authHeaders({bool jsonContent = false}) async {
    final headers = <String, String>{};
    if (jsonContent) {
      headers['Content-Type'] = 'application/json';
    }
    final token = await _authService.getIdToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<List<PaperSummary>> fetchPapers() async {
    final headers = await _authHeaders();
    final res = await _client
        .get(_uri('/api/papers'), headers: headers)
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) {
      throw Exception(_tryErrorMessage(res.body) ?? 'Failed to load papers (${res.statusCode})');
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final list = data['papers'] as List<dynamic>? ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(PaperSummary.fromJson)
        .toList();
  }

  Future<QuestionPaper> fetchPaperDetail(String paperId) async {
    final headers = await _authHeaders();
    final res = await _client
        .get(_uri('/api/papers/$paperId'), headers: headers)
        .timeout(const Duration(seconds: 6));
    if (res.statusCode != 200) {
      throw Exception(_tryErrorMessage(res.body) ?? 'Failed to load paper ($paperId)');
    }
    return QuestionPaper.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<QuestionPaper> uploadPaper({
    required String title,
    required String subject,
    required String examType,
    String? rawText,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final request = http.MultipartRequest('POST', _uri('/api/papers/upload'));
    request.headers.addAll(await _authHeaders());
    request.fields['title'] = title;
    request.fields['subject'] = subject;
    request.fields['examType'] = examType;
    if (rawText != null && rawText.trim().isNotEmpty) {
      request.fields['rawText'] = rawText.trim();
    }
    if (fileBytes != null && fileName != null) {
      request.files.add(
        http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
      );
    }

    final streamed = await _client.send(request).timeout(
          const Duration(seconds: 25),
        );
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode != 201) {
      final err = _tryErrorMessage(res.body) ?? 'Upload failed (${res.statusCode})';
      throw Exception(err);
    }
    return QuestionPaper.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<EnhancementSuggestion> enhanceQuestion({
    required String text,
    required BloomLevel currentLevel,
    required BloomLevel targetLevel,
    required int marks,
    required String subject,
    int variant = 0,
  }) async {
    final res = await _client
        .post(
          _uri('/api/questions/enhance'),
          headers: await _authHeaders(jsonContent: true),
          body: jsonEncode({
            'text': text,
            'currentLevel': currentLevel.code,
            'targetLevel': targetLevel.code,
            'marks': marks,
            'subject': subject,
            'variant': variant,
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (res.statusCode != 200) {
      throw Exception(_tryErrorMessage(res.body) ?? 'Enhancement failed');
    }
    return EnhancementSuggestion.fromJson(
      jsonDecode(res.body) as Map<String, dynamic>,
    );
  }

  Future<QuestionPaper> acceptQuestionUpdate({
    required String paperId,
    required String questionId,
    required String text,
    required BloomLevel bloomLevel,
    required String coTag,
    EnhancementSuggestion? enhancement,
  }) async {
    final res = await _client
        .patch(
          _uri('/api/papers/$paperId/questions/$questionId'),
          headers: await _authHeaders(jsonContent: true),
          body: jsonEncode({
            'text': text,
            'bloomLevel': bloomLevel.code,
            'coTag': coTag,
            'isEnhanced': true,
            'enhancement': enhancement?.toJson(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) {
      throw Exception(_tryErrorMessage(res.body) ?? 'Could not save question');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    return QuestionPaper.fromJson(body['paper'] as Map<String, dynamic>);
  }

  Future<QuestionPaper> submitToHod(String paperId) async {
    final res = await _client
        .post(
          _uri('/api/papers/$paperId/submit'),
          headers: await _authHeaders(),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_tryErrorMessage(res.body) ?? 'Submit failed (${res.statusCode})');
    }
    return QuestionPaper.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<String> exportMarkdown({
    required String paperId,
    required bool includeRubric,
    required bool includeCoPo,
  }) async {
    final res = await _client
        .get(
          _uri('/api/papers/$paperId/export', {
            'format': 'markdown',
            'includeRubric': includeRubric.toString(),
            'includeCoPo': includeCoPo.toString(),
          }),
          headers: await _authHeaders(),
        )
        .timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception(_tryErrorMessage(res.body) ?? 'Export failed (${res.statusCode})');
    }
    return res.body;
  }

  String? _tryErrorMessage(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic> && decoded['error'] is String) {
        return decoded['error'] as String;
      }
    } catch (_) {}
    return null;
  }
}
