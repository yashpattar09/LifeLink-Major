import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_selector/file_selector.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../services/notification_service.dart';

class SavedReport {
  final String id;
  final String reportName;
  final String summary;
  final String language;
  final DateTime uploadedAt;

  const SavedReport({
    required this.id,
    required this.reportName,
    required this.summary,
    required this.language,
    required this.uploadedAt,
  });

  factory SavedReport.fromFirestore(Map<String, dynamic> data, String id) =>
      SavedReport(
        id: id,
        reportName: data['reportName'] as String? ?? 'Health Report',
        summary: data['summary'] as String? ?? '',
        language: data['language'] as String? ?? 'English',
        uploadedAt: data['uploadedAt'] is Timestamp
            ? (data['uploadedAt'] as Timestamp).toDate()
            : DateTime.now(),
      );

  Map<String, dynamic> toFirestore() => {
        'reportName': reportName,
        'summary': summary,
        'language': language,
        'uploadedAt': Timestamp.fromDate(uploadedAt),
      };
}

class ReportProvider extends ChangeNotifier {
  XFile? _selectedFile;
  String _selectedLanguage = 'English';
  bool _isAnalyzing = false;
  String? _summary;
  String? _errorMessage;
  List<SavedReport> _savedReports = [];
  bool _loadingReports = false;

  static const String _apiKey = 'AIzaSyChV-voYingmpcA5P0_ZYn98tKH_Qus-YM';
  static const String _model = 'gemini-2.5-flash';

  XFile? get selectedFile => _selectedFile;
  String get selectedLanguage => _selectedLanguage;
  bool get isAnalyzing => _isAnalyzing;
  String? get summary => _summary;
  String? get errorMessage => _errorMessage;
  List<SavedReport> get savedReports => _savedReports;
  bool get loadingReports => _loadingReports;

  void setFile(XFile? file) {
    _selectedFile = file;
    _summary = null;
    _errorMessage = null;
    notifyListeners();
  }

  void setLanguage(String lang) {
    _selectedLanguage = lang;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> analyzeReport() async {
    if (_selectedFile == null || _isAnalyzing) return;
    _isAnalyzing = true;
    _errorMessage = null;
    _summary = null;
    notifyListeners();

    try {
      final fileBytes = await _selectedFile!.readAsBytes();
      final pdfBase64 = base64Encode(fileBytes);
      if (pdfBase64.isEmpty) throw Exception('Could not read PDF file');

      final model = GenerativeModel(model: _model, apiKey: _apiKey);

      String langInstruction = '';
      switch (_selectedLanguage) {
        case 'Hindi':
          langInstruction =
              '\n\nVERY IMPORTANT: Write your ENTIRE response in Hindi using Devanagari script. Every word must be in Hindi. Only keep essential medical terms in English if no Hindi equivalent exists.';
          break;
        case 'Marathi':
          langInstruction =
              '\n\nVERY IMPORTANT: Write your ENTIRE response in Marathi using Devanagari script. Every word must be in Marathi. Only keep essential medical terms in English if no Marathi equivalent exists.';
          break;
        case 'Kannada':
          langInstruction =
              '\n\nVERY IMPORTANT: Write your ENTIRE response in Kannada using Kannada script. Every word must be in Kannada. Only keep essential medical terms in English if no Kannada equivalent exists.';
          break;
      }

      final prompt =
          'You are a helpful medical assistant. Analyze this health report PDF and write a clear patient-friendly summary.\n\n'
          'Structure your response with exactly these four sections:\n\n'
          'KEY FINDINGS\n'
          '- List the main health indicators and their values\n\n'
          'RISK INDICATORS\n'
          '- List any concerning values or patterns\n\n'
          'SUGGESTED ACTIONS\n'
          '- List basic health advice and recommended next steps\n\n'
          'SIMPLE EXPLANATION\n'
          '- Explain what the results mean in plain everyday language\n\n'
          'Use a friendly, reassuring tone. Avoid medical jargon. Use short bullet points.\n'
          'End with: "Note: This is an AI-generated summary. Always consult a doctor for medical advice."$langInstruction';

      final response = await model.generateContent(
        [
          Content.multi([
            TextPart(prompt),
            DataPart('application/pdf', base64Decode(pdfBase64)),
          ]),
        ],
        generationConfig: GenerationConfig(
          temperature: 0.4,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 4096,
        ),
      );

      _summary = response.text ?? 'No summary generated';
      await NotificationService.instance.showReportReady();
    } on GenerativeAIException catch (e) {
      _errorMessage = 'AI Error: ${e.message}';
    } catch (e) {
      _errorMessage = 'Error: $e';
    } finally {
      _isAnalyzing = false;
      notifyListeners();
    }
  }

  Future<bool> saveReportToProfile() async {
    if (_summary == null) return false;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return false;

    try {
      final report = SavedReport(
        id: '',
        reportName: _selectedFile?.name ?? 'Health Report',
        summary: _summary!,
        language: _selectedLanguage,
        uploadedAt: DateTime.now(),
      );
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('reports')
          .add(report.toFirestore());
      await loadSavedReports();
      return true;
    } catch (e) {
      debugPrint('Save report error: $e');
      return false;
    }
  }

  Future<void> loadSavedReports() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    _loadingReports = true;
    notifyListeners();

    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('reports')
          .orderBy('uploadedAt', descending: true)
          .get();

      _savedReports = snap.docs
          .map((doc) => SavedReport.fromFirestore(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Load reports error: $e');
    } finally {
      _loadingReports = false;
      notifyListeners();
    }
  }

  Future<void> deleteReport(String reportId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('reports')
          .doc(reportId)
          .delete();
      _savedReports.removeWhere((r) => r.id == reportId);
      notifyListeners();
    } catch (e) {
      debugPrint('Delete report error: $e');
    }
  }

  Future<String?> exportSummaryAsPdf() async {
    if (_summary == null) return null;

    try {
      final doc = pw.Document();
      final summaryText = _summary!;

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          build: (ctx) => [
            pw.Text(
              'LifeLink — Health Report Summary',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'Generated: ${DateTime.now().toString().split('.').first}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            ),
            if (_selectedFile != null) ...[
              pw.Text(
                'Report: ${_selectedFile!.name}',
                style: const pw.TextStyle(
                    fontSize: 10, color: PdfColors.grey600),
              ),
            ],
            pw.Text(
              'Language: $_selectedLanguage',
              style: const pw.TextStyle(
                  fontSize: 10, color: PdfColors.grey600),
            ),
            pw.SizedBox(height: 20),
            pw.Divider(),
            pw.SizedBox(height: 16),
            pw.Text(
              summaryText,
              style: const pw.TextStyle(fontSize: 12, lineSpacing: 5),
            ),
            pw.SizedBox(height: 24),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.orange300),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Text(
                'This is an AI-generated summary. Always consult a qualified healthcare professional for medical advice.',
                style: const pw.TextStyle(
                    fontSize: 10, color: PdfColors.orange800),
              ),
            ),
          ],
        ),
      );

      final dir = await getApplicationDocumentsDirectory();
      final filename =
          'lifelink_summary_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(await doc.save());

      await OpenFilex.open(file.path);
      return file.path;
    } catch (e) {
      debugPrint('PDF export error: $e');
      return null;
    }
  }
}
