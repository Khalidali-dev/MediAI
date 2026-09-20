import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mediscanai/core/services/locale_service.dart';

import '../../domain/domain.dart';
import '../presentation.dart';

class SkinTriagePage extends StatefulWidget {
  const SkinTriagePage({super.key});

  @override
  State<SkinTriagePage> createState() => _SkinTriagePageState();
}

class _SkinTriagePageState extends State<SkinTriagePage> {
  final TextEditingController _symptomsController = TextEditingController(
    text: '',
  );
  final TextEditingController _medicationController = TextEditingController();

  final ImagePicker _picker = ImagePicker();
  String? _selectedImagePath;
  String _selectedLanguage = 'en';

  @override
  void dispose() {
    _symptomsController.dispose();
    _medicationController.dispose();

    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final isUrdu = LocaleService.isUrdu;

      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );
      if (picked == null) return;

      if (!mounted) return;

      final proceed = await _showClinicalCroppingGuidanceDialog(
        context,
        isUrdu,
      );
      if (!proceed || !mounted) return;

      final croppedFile = await ImageCropper().cropImage(
        sourcePath: picked.path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: isUrdu
                ? 'جلد کے نشان کا فریم (1:1)'
                : 'Clinical Lesion Cropper (1:1 Target)',
            toolbarColor: const Color(0xFF004D40),
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: const Color(0xFF00796B),
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
            aspectRatioPresets: [
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.ratio4x3,
            ],
            cropGridColor: const Color(0xFF80CBC4),
            cropFrameColor: const Color(0xFF00796B),
            cropGridRowCount: 2,
            cropGridColumnCount: 2,
          ),
          IOSUiSettings(
            title: isUrdu
                ? 'جلد کے نشان کا فریم (1:1)'
                : 'Clinical Lesion Cropper (1:1 Target)',
            aspectRatioPresets: [
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.ratio4x3,
            ],
          ),
        ],
      );

      if (croppedFile != null) {
        setState(() => _selectedImagePath = croppedFile.path);
        if (!mounted) return;
        context.read<TriageBloc>().add(
          PickAndAnalyzeImage(imagePath: croppedFile.path),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isUrdu
                  ? 'کراپنگ منسوخ کر دی گئی۔ AI تجزیہ کے لیے تصویر کا فریم بنانا ضروری ہے۔'
                  : 'Cropping canceled. Skin lesion framing is required for AI triage analysis.',
            ),
            backgroundColor: const Color(0xFF004D40),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to acquire lesion image: $e')),
      );
    }
  }

  Future<bool> _showClinicalCroppingGuidanceDialog(
    BuildContext context,
    bool isUrdu,
  ) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2F1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.crop_square_rounded,
                          color: Color(0xFF004D40),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isUrdu
                                  ? 'کلینیکل فریم رہنمائی'
                                  : 'Clinical Framing Guidance',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF004D40),
                              ),
                            ),
                            Text(
                              isUrdu ? 'بہترین تشخیصی درستگی کے لیے ہدایات' : 'Target only the lesion for accurate AI triage',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F9FA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE0E0E0)),
                    ),
                    child: Column(
                      children: [
                        _buildInstructionRow(
                          icon: Icons.filter_center_focus_rounded,
                          title: isUrdu
                              ? '1:1 مربع تناسب'
                              : '1:1 Square Target',
                          desc: isUrdu
                              ? 'میڈی اسکین اے آئی کے مطابق نشان کو درمیان میں 1:1 فریم کریں۔'
                              : 'Recommended default for MediScan AI 224x224 neural model.',
                          isUrdu: isUrdu,
                        ),
                        const Divider(height: 16),
                        _buildInstructionRow(
                          icon: Icons.blur_off_rounded,
                          title: isUrdu ? 'صرف متاثرہ حصہ' : 'Isolate Lesion',
                          desc: isUrdu
                              ? 'کپڑے، بال اور غیر متعلقہ پس منظر فریم سے خارج رکھیں۔'
                              : 'Exclude clothing, shadows, and surrounding background objects.',
                          isUrdu: isUrdu,
                        ),
                        const Divider(height: 16),
                        _buildInstructionRow(
                          icon: Icons.cloud_done_outlined,
                          title: isUrdu
                              ? 'محفوظ آرکائیو'
                              : 'Original Preserved',
                          desc: isUrdu
                              ? 'مکمل اصلی تصویر پس منظر میں کلاؤڈ پر محفوظ کی جا رہی ہے۔'
                              : 'Full-resolution uncropped original is uploaded in background.',
                          isUrdu: isUrdu,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF004D40),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.crop_rounded),
                    label: Text(
                      isUrdu ? 'فریم اور کراپ کریں' : 'Adjust & Crop Lesion',
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(
                      isUrdu ? 'منسوخ کریں' : 'Cancel',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    return result ?? false;
  }

  Widget _buildInstructionRow({
    required IconData icon,
    required String title,
    required String desc,
    required bool isUrdu,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: const Color(0xFF00796B)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF004D40),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(fontSize: 11.5, color: Colors.black87),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LocaleService.currentLocale,
      builder: (context, locale, _) {
        final isUrdu = locale.languageCode == 'ur';
        _selectedLanguage = locale.languageCode;

        return Directionality(
          textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            backgroundColor: const Color(0xFFF7F9FA),
            appBar: AppBar(
              backgroundColor: const Color(0xFF004D40),
              foregroundColor: Colors.white,
              elevation: 0,
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.healing_rounded, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isUrdu ? 'میڈی اسکین AI' : 'MediScan AI',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          isUrdu
                              ? 'مصنوعی ذہانت پر مبنی کلینیکل فیصلہ سازی'
                              : 'AI-Powered Clinical Decision Support',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white70,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                _buildLanguageToggle(),
                IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: isUrdu ? 'ری سیٹ کریں' : 'Reset Triage',
                  onPressed: () {
                    setState(() => _selectedImagePath = null);
                    context.read<TriageBloc>().add(const ResetTriage());
                  },
                ),
              ],
            ),
            body: BlocConsumer<TriageBloc, TriageState>(
              listener: (context, state) {
                if (state is TriageFailure) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.message),
                      backgroundColor: Colors.red.shade800,
                    ),
                  );
                }
              },
              builder: (context, state) {
                final isVerifying = state is TriageVerifyingSkin;
                final isAnalyzing = state is TriageAnalyzingSkin;
                final isGenerating = state is TriageGeneratingGenUi;

                final SkinVerificationResult? rejectedResult = switch (state) {
                  TriageSkinRejected r => r.verificationResult,
                  _ => null,
                };

                final SkinVerificationResult? verifiedResult = switch (state) {
                  TriageSkinAnalyzed s => s.verificationResult,
                  _ => null,
                };

                final SkinAnalysisEntity? skinAnalysis = switch (state) {
                  TriageSkinAnalyzed s => s.skinAnalysis,
                  TriageSkinRejected r => SkinAnalysisEntity(
                    conditionName:
                        'Invalid Capture: Non-Skin / ${r.verificationResult.detectedObject}',
                    confidence: 0.0,
                    rawProbabilities: {'Invalid Surface': 1.0},
                    isHighRisk: false,
                    imagePath: r.imagePath,
                    explanation: r.verificationResult.rejectionReasonEn,
                  ),
                  TriageGeneratingGenUi g => g.skinAnalysis,
                  TriageSuccess s => s.summary.skinAnalysis,
                  _ => null,
                };

                final summary = state is TriageSuccess ? state.summary : null;

                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildLesionCaptureCard(
                        isAnalyzing: isAnalyzing,
                        isVerifying: isVerifying,
                        skinAnalysis: skinAnalysis,
                        rejectedResult: rejectedResult,
                        verifiedResult: verifiedResult,
                        isUrdu: isUrdu,
                      ),
                      const SizedBox(height: 16),
                      _buildClinicalInputsCard(
                        isGenerating || summary != null,
                        isUrdu,
                      ),
                      const SizedBox(height: 16),
                      _buildOrchestrationAction(
                        isGenerating,
                        skinAnalysis,
                        summary != null,
                        isUrdu,
                      ),
                      const SizedBox(height: 20),
                      if (summary != null) ...[
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome,
                              color: Color(0xFF00796B),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isUrdu
                                    ? 'کلینیکل ٹرائیج اور مریض کی رہنمائی'
                                    : 'Clinical Triage Synthesis',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF004D40),
                                ),
                                softWrap: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        GenUiSurfaceView(
                          summary: summary,
                          initialLanguage: _selectedLanguage,
                          imageFile: _selectedImagePath != null
                              ? File(_selectedImagePath!)
                              : null,
                          onLanguageChanged: (lang) {
                            setState(() => _selectedLanguage = lang);
                          },
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguageToggle() {
    final isUrdu = LocaleService.isUrdu;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                setState(() => _selectedLanguage = 'en');
                LocaleService.setLocale('en');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: !isUrdu ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'EN',
                  style: TextStyle(
                    color: !isUrdu ? const Color(0xFF004D40) : Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () {
                setState(() => _selectedLanguage = 'ur');
                LocaleService.setLocale('ur');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isUrdu ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'اردو',
                  style: TextStyle(
                    color: isUrdu ? const Color(0xFF004D40) : Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLesionCaptureCard({
    required bool isAnalyzing,
    required bool isVerifying,
    required SkinAnalysisEntity? skinAnalysis,
    required SkinVerificationResult? rejectedResult,
    required SkinVerificationResult? verifiedResult,
    required bool isUrdu,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.camera_alt_outlined, color: Color(0xFF00796B)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isUrdu
                        ? 'جلد کے داغ اور تل کا تصویری معائنہ'
                        : 'Dermatological Lesion Analysis',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                    softWrap: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_selectedImagePath != null &&
                File(_selectedImagePath!).existsSync()) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_selectedImagePath!),
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (isVerifying) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2F1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF80CBC4),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    const LinearProgressIndicator(
                      color: Color(0xFF00796B),
                      backgroundColor: Colors.white70,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.security_rounded,
                          size: 20,
                          color: Color(0xFF004D40),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isUrdu
                                ? 'انسانی جلد کی تصدیق جاری ہے...'
                                : 'Verifying Human Skin',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF004D40),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isUrdu
                          ? 'چھت یا غیر جلدی اشیاء کے غلط الرٹس روکنے کے لیے پری اسکریننگ'
                          : 'Pre-screening image with MediAi Multimodal to eliminate false alarms',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.black54,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ] else if (isAnalyzing) ...[
              const LinearProgressIndicator(color: Color(0xFF00796B)),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  isUrdu
                      ? 'محفوظ پس منظر میں تصویری معائنے کا تجزیہ جاری ہے...'
                      : 'Analyzing lesion imaging in secure background isolate...',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.photo_camera, size: 18),
                      label: Text(isUrdu ? 'کیمرا' : 'Camera'),
                      onPressed: () => _pickImage(ImageSource.camera),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.photo_library, size: 18),
                      label: Text(isUrdu ? 'گیلری' : 'Gallery'),
                      onPressed: () => _pickImage(ImageSource.gallery),
                    ),
                  ),
                ],
              ),
            ],
            if (skinAnalysis != null) ...[
              const Divider(height: 24),
              if (verifiedResult != null && verifiedResult.isValidSkin) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2F1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF80CBC4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 15,
                        color: Color(0xFF004D40),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        isUrdu
                            ? 'انسانی تصویر کی تصدیق شدہ'
                            : 'Human Subject Verified',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF004D40),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (skinAnalysis.conditionName.contains('Invalid Capture') ||
                  rejectedResult != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.shade700, width: 2.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.shade900.withValues(alpha: 0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.cancel_outlined,
                          color: Colors.red.shade900,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    isUrdu
                                        ? 'کوئی انسان نہیں ملا'
                                        : 'No Human Detected',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red.shade900,
                                      letterSpacing: isUrdu ? 0.0 : 0.8,
                                    ),
                                    softWrap: true,
                                  ),
                                ),
                                if (rejectedResult != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade200,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      rejectedResult.detectedObject,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red.shade900,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isUrdu
                                  ? (rejectedResult?.rejectionReasonUr ??
                                        'شناخت شدہ: ${rejectedResult?.detectedObject ?? "غیر انسانی شے"}۔ برائے مہربانی متاثرہ فرد یا جلد کی تصویر لیں۔')
                                  : (rejectedResult?.rejectionReasonEn ??
                                        'Detected: ${rejectedResult?.detectedObject ?? "Inanimate object"}. Please take a photo showing a person or skin.'),
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.45,
                                color: Colors.red.shade900,
                                fontWeight: FontWeight.w500,
                              ),
                              softWrap: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (skinAnalysis.conditionName.contains(
                    'No Clear Lesion Detected',
                  ) ||
                  skinAnalysis.confidence < 0.75) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFA7F3D0),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF047857).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Color(0xFFD1FAE5),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.health_and_safety_outlined,
                              color: Color(0xFF065F46),
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        isUrdu
                                            ? 'طبی جانچ: محفوظ اور نارمل جلد'
                                            : 'CLINICAL STATUS: REASSURING BASELINE',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: isUrdu ? 0.0 : 0.8,
                                          color: const Color(0xFF047857),
                                        ),
                                        softWrap: true,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFD1FAE5),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(0xFF6EE7B7),
                                        ),
                                      ),
                                      child: Text(
                                        '${(skinAnalysis.confidence * 100).toStringAsFixed(1)}% Certainty',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: Color(0xFF065F46),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isUrdu ? 'کوئی واضح جلدی داغ یا تل نہیں ملا' : 'No Clear Lesion Detected / Healthy Skin',
                                  style: TextStyle(
                                    fontSize: isUrdu ? 15 : 14.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF064E3B),
                                    height: 1.25,
                                  ),
                                  softWrap: true,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  isUrdu
                                      ? (skinAnalysis.explanation != null
                                            ? 'طبی یقین کے ساتھ جلد پر کوئی نمایاں داغ، تل یا غیر معمولی ابھار نہیں پایا گیا۔ جلد کی سطح عام اور بے ضرر دکھائی دیتی ہے۔'
                                            : 'طبی یقین کے ساتھ جلد پر کوئی نمایاں داغ یا تل نہیں پایا گیا۔')
                                      : (skinAnalysis.explanation ??
                                            'No distinct dermatological lesion or mole detected with clinical certainty. The scanned skin exhibits uniform, non-malignant characteristics.'),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    height: 1.45,
                                    color: Color(0xFF065F46),
                                    fontWeight: FontWeight.w500,
                                  ),
                                  softWrap: true,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ExpansionTile(
                        title: Text(
                          isUrdu
                              ? 'امکانی تشخیصی تفصیلات (75% سے کم غیر حتمی امکانات)'
                              : 'Model Probabilities (Below 75% Clinical Threshold)',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF047857),
                          ),
                        ),
                        tilePadding: EdgeInsets.zero,
                        children: skinAnalysis.rawProbabilities.entries.map((
                          e,
                        ) {
                          final itemLayman =
                              ClinicalTerminologyMapper.mapToLayman(e.key);

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: isUrdu
                                          ? Text(
                                              '${itemLayman.urdu} (${e.key})',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            )
                                          : Text(
                                              '${itemLayman.english} (${e.key})',
                                              style: const TextStyle(
                                                fontSize: 11.5,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                    ),
                                    Text(
                                      '${(e.value * 100).toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF065F46),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: e.value.clamp(0.0, 1.0),
                                    backgroundColor: Colors.grey.shade200,
                                    color: const Color(0xFF10B981),
                                    minHeight: 4,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Builder(
                  builder: (context) {
                    final laymanTerm = ClinicalTerminologyMapper.mapToLayman(
                      skinAnalysis.conditionName,
                    );
                    final laymanTitle = isUrdu
                        ? laymanTerm.urdu
                        : laymanTerm.english;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isUrdu
                                        ? 'ابتدائی تشخیص (مریض کے لیے عام فہم):'
                                        : 'PRIMARY DIAGNOSIS (PATIENT VIEW):',
                                    style: TextStyle(
                                      fontSize: 10,
                                      letterSpacing: isUrdu ? 0.0 : 1.1,
                                      fontWeight: FontWeight.bold,
                                      color: skinAnalysis.isHighRisk
                                          ? Colors.red
                                          : Colors.teal,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    laymanTitle,
                                    style: TextStyle(
                                      fontSize: isUrdu ? 16.5 : 15.5,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black87,
                                      height: 1.25,
                                    ),
                                    softWrap: true,
                                  ),
                                  const SizedBox(height: 4),
                                  if (isUrdu) ...[
                                    Row(
                                      children: [
                                        Text(
                                          'طبی اصطلاح: ',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                        Expanded(
                                          child: Directionality(
                                            textDirection: TextDirection.ltr,
                                            child: Text(
                                              skinAnalysis.conditionName,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey.shade700,
                                                fontStyle: FontStyle.italic,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ] else ...[
                                    Text(
                                      'Scientific: ${skinAnalysis.conditionName}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                        fontStyle: FontStyle.italic,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: skinAnalysis.isHighRisk
                                    ? Colors.red.shade50
                                    : Colors.teal.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: skinAnalysis.isHighRisk
                                      ? Colors.red.shade300
                                      : Colors.teal.shade300,
                                ),
                              ),
                              child: isUrdu
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Directionality(
                                          textDirection: TextDirection.ltr,
                                          child: Text(
                                            '${(skinAnalysis.confidence * 100).toStringAsFixed(1)}%',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: skinAnalysis.isHighRisk
                                                  ? Colors.red.shade900
                                                  : Colors.teal.shade900,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'یقینی شرح',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: skinAnalysis.isHighRisk
                                                ? Colors.red.shade900
                                                : Colors.teal.shade900,
                                          ),
                                        ),
                                      ],
                                    )
                                  : Text(
                                      '${(skinAnalysis.confidence * 100).toStringAsFixed(1)}% Confidence',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: skinAnalysis.isHighRisk
                                            ? Colors.red.shade900
                                            : Colors.teal.shade900,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ExpansionTile(
                          title: Text(
                            isUrdu
                                ? 'امکانی تشخیصی تفصیلات (دیگر امکانات)'
                                : 'Differential Diagnosis Probabilities',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          tilePadding: EdgeInsets.zero,
                          children: skinAnalysis.rawProbabilities.entries.map((
                            e,
                          ) {
                            final itemLayman =
                                ClinicalTerminologyMapper.mapToLayman(e.key);

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: isUrdu
                                            ? Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      itemLayman.urdu,
                                                      style: const TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                      ),
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Directionality(
                                                    textDirection:
                                                        TextDirection.ltr,
                                                    child: Text(
                                                      '(${e.key})',
                                                      style: TextStyle(
                                                        fontSize: 10.5,
                                                        color: Colors
                                                            .grey
                                                            .shade600,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              )
                                            : Text(
                                                '${itemLayman.english} (${e.key})',
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                      ),
                                      const SizedBox(width: 8),
                                      Directionality(
                                        textDirection: TextDirection.ltr,
                                        child: Text(
                                          '${(e.value * 100).toStringAsFixed(1)}%',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: e.value.clamp(0.0, 1.0),
                                      backgroundColor: Colors.grey.shade200,
                                      color:
                                          e.key.toLowerCase().contains(
                                            'melanoma',
                                          )
                                          ? Colors.red
                                          : const Color(0xFF00796B),
                                      minHeight: 5,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildClinicalInputsCard(bool isReadOnly, bool isUrdu) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notes_rounded, color: Color(0xFF00796B)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isUrdu
                        ? 'مریض کی علامات اور ادویات کی تفصیل'
                        : 'Clinical Context & Active Medications',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                    softWrap: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _symptomsController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: isUrdu
                    ? 'علامات اور کیفیت کی تفصیل'
                    : 'Patient Symptoms & Evolution',
                hintText: isUrdu
                    ? 'تل کے سائز، رنگ، خارش یا خون آنے کی تفصیل درج کریں...'
                    : 'Enter duration, changes in shape/color, itchiness...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _medicationController,
              decoration: InputDecoration(
                labelText: isUrdu
                    ? 'زیر استعمال ادویات (حفاظتی جانچ)'
                    : 'Active Medication (Safety Check)',
                hintText: isUrdu
                    ? 'مثلاً بروفن / آئیبوپروفین یا کوئی اور دوا'
                    : 'e.g. Ibuprofen, Metformin, Warfarin',
                prefixIcon: const Icon(Icons.medication_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrchestrationAction(
    bool isGenerating,
    SkinAnalysisEntity? skinAnalysis,
    bool hasReport,
    bool isUrdu,
  ) {
    final bool isInvalidImage =
        skinAnalysis?.conditionName.contains('Invalid Capture') ?? false;
    final bool isActionDisabled =
        isGenerating || skinAnalysis == null || isInvalidImage;

    final label = isGenerating
        ? (isUrdu
              ? 'طبی رپورٹ تیار کی جا رہی ہے...'
              : 'Synthesizing Clinical Report...')
        : (skinAnalysis == null
              ? (isUrdu
                    ? 'ٹرائیج شروع کرنے کے لیے تصویر منتخب کریں'
                    : 'Scan Lesion to Enable Triage')
              : (isInvalidImage
                    ? (isUrdu
                          ? 'جلد کی درست تصویر درکار ہے (بٹن غیر فعال)'
                          : 'Valid Skin Image Required (Button Disabled)')
                    : (isUrdu
                          ? 'جامع کلینیکل ٹرائیج رپورٹ حاصل کریں'
                          : 'Synthesize Clinical Triage Report')));

    return SizedBox(
      height: 52,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: isInvalidImage
              ? Colors.grey.shade400
              : const Color(0xFF004D40),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: isActionDisabled
            ? null
            : () {
                context.read<TriageBloc>().add(
                  SubmitFullTriage(
                    symptoms: _symptomsController.text.trim(),
                    medication: _medicationController.text.trim(),
                  ),
                );
              },
        icon: isGenerating
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Icon(isInvalidImage ? Icons.block : Icons.auto_awesome),
        label: Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
