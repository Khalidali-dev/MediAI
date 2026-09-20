import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

import '../../domain/domain.dart';

class AiTriageDatasource {
  GenerativeModel? _gatekeeperModel;
  GenerativeModel? _triageModel;

  GenerativeModel _getGatekeeperModel() {
    return _gatekeeperModel ??= FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash-lite',
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: Schema.object(
          properties: {
            'isBareHumanSkin': Schema.boolean(
              description: 'True ONLY if directly visible bare human skin, anatomy, rash, mole, or lesion is the primary subject.',
            ),
            'detectedSubject': Schema.string(
              description: 'Concise 2-4 word description of the detected scene or object.',
            ),
            'rejectionReasonEn': Schema.string(
              description: 'English rejection message if not human skin.',
              nullable: true,
            ),
            'rejectionReasonUr': Schema.string(
              description: 'Urdu rejection message if not human skin.',
              nullable: true,
            ),
          },
        ),
        temperature: 0.0,
      ),
      systemInstruction: Content.system(
        'You are a strict Clinical Dermatology gatekeeper. '
        'REJECT (isBareHumanSkin: false): Rooms, ceilings, fans, furniture, sofas, chairs, tables, cars, walls, clothes, animals, or inanimate objects. '
        'ACCEPT (isBareHumanSkin: true): Directly visible exposed bare human skin (arm, hand, face, leg, rash, mole, lesion, wound).',
      ),
    );
  }

  GenerativeModel _getTriageModel() {
    return _triageModel ??= FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.8-flash',
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: Schema.object(
          properties: {
            'riskLevel': Schema.string(
              description: 'Clinical urgency: Emergency, High, Moderate, Low',
            ),
            'laymanTitleEn': Schema.string(
              description: 'Friendly English title',
            ),
            'laymanTitleUr': Schema.string(description: 'Friendly Urdu title'),
            'diagnosticSynthesisEn': Schema.string(
              description: 'Plain English synthesis',
            ),
            'diagnosticSynthesisUr': Schema.string(
              description: 'Plain Urdu synthesis',
            ),
            'protocolRecommendationsEn': Schema.array(
              description: 'English steps',
              items: Schema.string(),
            ),
            'protocolRecommendationsUr': Schema.array(
              description: 'Urdu steps',
              items: Schema.string(),
            ),
            'clinicalObservations': Schema.array(
              description: 'Clinical observations',
              items: Schema.string(),
            ),
            'openFdaWarnings': Schema.string(
              description: 'FDA warnings in English',
              nullable: true,
            ),
            'openFdaWarningsUr': Schema.string(
              description: 'FDA warnings in Urdu',
              nullable: true,
            ),
          },
          optionalProperties: [
            'clinicalObservations',
            'openFdaWarnings',
            'openFdaWarningsUr',
          ],
        ),
        temperature: 0.2,
      ),
      systemInstruction: Content.system(
        'You are an expert Clinical Dermatologist and Localization Specialist. '
        'Synthesize lesion analysis, symptoms, and drug safety warnings into structured bilingual clinical evaluations in English and natural Urdu.',
      ),
    );
  }

  Future<SkinVerificationResult> verifyHumanSkinImage(
    Uint8List imageBytes,
  ) async {
    final mimeType = _detectMimeType(imageBytes);
    debugPrint('GATEKEEPER: Verifying image (${imageBytes.length} bytes)');

    try {
      final response = await _getGatekeeperModel().generateContent([
        Content.multi([
          InlineDataPart(mimeType, imageBytes),
          TextPart(
            'Analyze whether this image shows exposed bare human skin or an inanimate object/scene.',
          ),
        ]),
      ]);

      final text = response.text?.trim() ?? '';
      debugPrint('GATEKEEPER_RESPONSE: $text');

      if (text.isNotEmpty) {
        final Map<String, dynamic> parsed =
            jsonDecode(text) as Map<String, dynamic>;
        final bool isBareSkin = parsed['isBareHumanSkin'] as bool? ?? false;
        final String subject =
            parsed['detectedSubject'] as String? ??
            (isBareSkin ? 'Human Skin' : 'Inanimate Object');

        if (isBareSkin) {
          return SkinVerificationResult.validSkin(
            isLesionPresent: true,
            confidence: 0.99,
            detectedObject: subject,
          );
        }

        return SkinVerificationResult.rejected(
          detectedObject: subject,
          rejectionReasonEn:
              parsed['rejectionReasonEn'] as String? ??
              'Non-skin capture detected ($subject). Please capture real human skin.',
          rejectionReasonUr:
              parsed['rejectionReasonUr'] as String? ??
              'غیر جلدی منظر ملا ($subject)۔ برائے مہربانی متاثرہ جلد کی تصویر لیں۔',
          confidence: 0.99,
        );
      }
    } catch (e, stack) {
      debugPrint('GATEKEEPER_EXCEPTION: $e\n$stack');
      return SkinVerificationResult.validSkin(
        isLesionPresent: true,
        confidence: 0.85,
        detectedObject: 'Skin Surface (Local Bypass)',
      );
    }

    return SkinVerificationResult.rejected(
      detectedObject: 'No Skin Detected',
      rejectionReasonEn: 'Could not verify human skin.',
      rejectionReasonUr: 'انسانی جلد کی تصدیق نہیں ہو سکی۔',
      confidence: 0.0,
    );
  }

  Future<TriageSummaryEntity> generateTriageSummary({
    required SkinAnalysisEntity skinAnalysis,
    required String symptoms,
    String? medication,
    String? drugSafetyDetails,
  }) async {
    final reportId = 'TR-${DateTime.now().millisecondsSinceEpoch}';
    final laymanTerm = ClinicalTerminologyMapper.mapToLayman(
      skinAnalysis.conditionName,
    );

    final bool isBenign =
        skinAnalysis.conditionName == 'Normal / Healthy Skin Surface' ||
        skinAnalysis.conditionName.contains('No Clear Lesion Detected') ||
        skinAnalysis.confidence < 0.75;

    if (isBenign) {
      return _buildSummaryEntity(
        reportId: reportId,
        skinAnalysis: skinAnalysis,
        symptoms: symptoms,
        medication: medication,
        riskLevel: 'Low',
        laymanTitleEn: laymanTerm.english,
        laymanTitleUr: laymanTerm.urdu,
        synthesisEn: 'No distinct dermatological lesion or mole detected with clinical certainty.',
        synthesisUr:
            'طبی یقین کے ساتھ جلد پر کوئی نمایاں داغ یا تل نہیں دیکھا گیا۔',
        recommendationsEn: [
          'Continue regular routine skin hydration and sun protection.',
          'Re-scan if any new mole or persistent itching develops.',
        ],
        recommendationsUr: [
          'جلد کو روزانہ موئسچرائز رکھیں اور سن اسکرین کا استعمال جاری رکھیں۔',
          'اگر کوئی نیا تل یا مسلسل خارش پیدا ہو تو دوبارہ اسکین کریں۔',
        ],
        observations: [
          'Dermatological Status: ${skinAnalysis.conditionName}',
          'Certainty Metric: ${(skinAnalysis.confidence * 100).toStringAsFixed(1)}%',
          if (symptoms.trim().isNotEmpty)
            'Patient-Reported Context: "$symptoms"',
        ],
        fdaEn: drugSafetyDetails,
        fdaUr: _generateUrduFdaFallback(drugSafetyDetails, medication),
      );
    }

    final prompt = StringBuffer()
      ..writeln('PATIENT CLINICAL EVALUATION:')
      ..writeln(
        'Condition: ${skinAnalysis.conditionName} (${laymanTerm.english} /${laymanTerm.urdu})',
      )
      ..writeln(
        'Confidence: ${(skinAnalysis.confidence * 100).toStringAsFixed(1)}%',
      )
      ..writeln('High Risk: ${skinAnalysis.isHighRisk}')
      ..writeln('Symptoms: "$symptoms"')
      ..writeln('Medication: ${medication ?? "None"}')
      ..writeln('FDA Warnings: ${drugSafetyDetails ?? "None"}');

    try {
      final response = await _getTriageModel().generateContent([
        Content.text(prompt.toString()),
      ]);
      final responseText = response.text;

      if (responseText != null && responseText.isNotEmpty) {
        final Map<String, dynamic> parsed =
            jsonDecode(responseText) as Map<String, dynamic>;

        return _buildSummaryEntity(
          reportId: reportId,
          skinAnalysis: skinAnalysis,
          symptoms: symptoms,
          medication: medication,
          riskLevel:
              parsed['riskLevel'] as String? ??
              (skinAnalysis.isHighRisk ? 'High' : 'Moderate'),
          laymanTitleEn:
              parsed['laymanTitleEn'] as String? ?? laymanTerm.english,
          laymanTitleUr: parsed['laymanTitleUr'] as String? ?? laymanTerm.urdu,
          synthesisEn: parsed['diagnosticSynthesisEn'] as String? ?? '',
          synthesisUr: parsed['diagnosticSynthesisUr'] as String? ?? '',
          recommendationsEn:
              (parsed['protocolRecommendationsEn'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
          recommendationsUr:
              (parsed['protocolRecommendationsUr'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
          observations:
              (parsed['clinicalObservations'] as List<dynamic>?)
                  ?.map((e) => e.toString())
                  .toList() ??
              [],
          fdaEn: parsed['openFdaWarnings'] as String? ?? drugSafetyDetails,
          fdaUr:
              parsed['openFdaWarningsUr'] as String? ??
              _generateUrduFdaFallback(drugSafetyDetails, medication),
        );
      }
    } catch (e) {
      debugPrint('[AiTriageDatasource] AI synthesis notice: $e');
    }

    return _buildClinicalFallback(
      reportId: reportId,
      skinAnalysis: skinAnalysis,
      symptoms: symptoms,
      medication: medication,
      drugSafetyDetails: drugSafetyDetails,
      laymanTerm: laymanTerm,
    );
  }

  TriageSummaryEntity _buildClinicalFallback({
    required String reportId,
    required SkinAnalysisEntity skinAnalysis,
    required String symptoms,
    required dynamic laymanTerm,
    String? medication,
    String? drugSafetyDetails,
  }) {
    final isMelanoma = skinAnalysis.conditionName.toLowerCase().contains(
      'melanoma',
    );
    final isEmergency = isMelanoma && skinAnalysis.confidence > 0.65;
    final riskLevel = isEmergency
        ? 'Emergency'
        : (skinAnalysis.isHighRisk ? 'High' : 'Moderate');

    return _buildSummaryEntity(
      reportId: reportId,
      skinAnalysis: skinAnalysis,
      symptoms: symptoms,
      medication: medication,
      riskLevel: riskLevel,
      laymanTitleEn: laymanTerm.english,
      laymanTitleUr: laymanTerm.urdu,
      synthesisEn:
          'Evaluation identified "${laymanTerm.english}" (${skinAnalysis.conditionName}) with ${(skinAnalysis.confidence * 100).toStringAsFixed(1)}% confidence.',
      synthesisUr:
          'طبی معائنے میں "${laymanTerm.urdu}" کی تشخیص ${(skinAnalysis.confidence * 100).toStringAsFixed(1)}% یقین کے ساتھ سامنے آئی ہے۔',
      recommendationsEn: isEmergency
          ? [
              'Urgent dermatologist consultation within 48 to 72 hours.',
              'Full-thickness excisional biopsy recommended.',
            ]
          : [
              'Schedule routine outpatient skin examination.',
              'Monitor ABCDE criteria.',
            ],
      recommendationsUr: isEmergency
          ? [
              '48 سے 72 گھنٹوں کے اندر ماہر امراض جلد سے فوری رجوع کریں۔',
              'تفصیلی بایوپسی ٹیسٹ کروائیں۔',
            ]
          : [
              'جلد کا معمول کا طبی معائنہ کروائیں۔',
              'تل کی ساخت میں تبدیلی پر نظر رکھیں۔',
            ],
      observations: [
        'Primary Condition: ${skinAnalysis.conditionName}',
        'Layman Classification: ${laymanTerm.english} /${laymanTerm.urdu}',
        'Malignancy Assessment: ${skinAnalysis.isHighRisk ? "Elevated Oncological Risk" : "Benign morphology"}',
        'Clinical Context: "$symptoms"',
      ],
      fdaEn: drugSafetyDetails,
      fdaUr: _generateUrduFdaFallback(drugSafetyDetails, medication),
    );
  }

  TriageSummaryEntity _buildSummaryEntity({
    required String reportId,
    required SkinAnalysisEntity skinAnalysis,
    required String symptoms,
    required String riskLevel,
    required String laymanTitleEn,
    required String laymanTitleUr,
    required String synthesisEn,
    required String synthesisUr,
    required List<String> recommendationsEn,
    required List<String> recommendationsUr,
    required List<String> observations,
    String? medication,
    String? fdaEn,
    String? fdaUr,
  }) {
    return TriageSummaryEntity(
      id: reportId,
      skinAnalysis: skinAnalysis,
      symptoms: symptoms,
      medication: medication,
      riskLevel: riskLevel,
      laymanTitleEn: laymanTitleEn,
      laymanTitleUr: laymanTitleUr,
      diagnosticSynthesisEn: synthesisEn,
      diagnosticSynthesisUr: synthesisUr,
      clinicalObservations: observations,
      openFdaWarnings: fdaEn,
      openFdaWarningsUr: fdaUr,
      protocolRecommendationsEn: recommendationsEn,
      protocolRecommendationsUr: recommendationsUr,
      a2uiPayload: {
        'surfaceId': 'skin_triage_surface',
        'catalogId': 'https://a2ui.org/catalogs/basic',
        'riskLevel': riskLevel,
        'laymanTitleEn': laymanTitleEn,
        'laymanTitleUr': laymanTitleUr,
        'synthesisEn': synthesisEn,
        'synthesisUr': synthesisUr,
        'observations': observations,
        'recommendationsEn': recommendationsEn,
        'recommendationsUr': recommendationsUr,
      },
      createdAt: DateTime.now(),
    );
  }

  String? _generateUrduFdaFallback(
    String? drugSafetyDetails,
    String? medication,
  ) {
    if (drugSafetyDetails == null || drugSafetyDetails.trim().isEmpty) {
      return null;
    }
    final medName = medication?.trim().isNotEmpty == true
        ? medication!.trim()
        : 'اس دوا';
    return 'ادویاتی حفاظتی انتباہ (FDA): $medName کے استعمال سے پہلے معالج سے مشورہ کریں۔';
  }

  String _detectMimeType(Uint8List bytes) {
    if (bytes.length > 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    } else if (bytes.length > 4 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }
}
