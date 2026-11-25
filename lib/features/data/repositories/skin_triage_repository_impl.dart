import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/services/iot_vitals_service.dart';
import '../../../../core/services/on_device_triage_synthesis_engine.dart';
import '../../../../core/services/patient_profile_service.dart';
import '../../domain/domain.dart';
import '../datasources/datasources.dart';

class SkinTriageRepositoryImpl implements ISkinTriageRepository {
  final SkinTfliteDatasource _skinDatasource;
  final DrapPharmacologyDatasource _drapDatasource;
  final AiTriageDatasource _aiTriageDatasource;
  final FirebaseFirestore _firestore;

  SkinTriageRepositoryImpl({
    SkinTfliteDatasource? skinDatasource,
    DrapPharmacologyDatasource? drapDatasource,
    AiTriageDatasource? aiTriageDatasource,
    FirebaseFirestore? firestore,
  }) : _skinDatasource = skinDatasource ?? SkinTfliteDatasource(),
       _drapDatasource = drapDatasource ?? DrapPharmacologyDatasource(),
       _aiTriageDatasource = aiTriageDatasource ?? AiTriageDatasource(),
       _firestore = firestore ?? FirebaseFirestore.instance;

  AiTriageDatasource get aiTriageDatasource => _aiTriageDatasource;

  @override
  Future<SkinAnalysisEntity> analyzeSkinLesion({
    required String imagePath,
    required Uint8List modelBytes,
    required List<String> labels,
  }) async {
    final model = await _skinDatasource.runInference(
      imagePath: imagePath,
      modelBytes: modelBytes,
      labels: labels,
    );
    return model.toEntity();
  }

  @override
  Future<String?> fetchDrugSafetyInfo(String medicationName) async {
    final clean = medicationName.trim();
    if (clean.isEmpty) return null;
    return _drapDatasource.fetchDrugSafetyInfo(clean);
  }

  @override
  Future<TriageSummaryEntity> generateTriageSummary({
    required SkinAnalysisEntity skinAnalysis,
    required String symptoms,
    String? medication,
    String? drugSafetyDetails,
  }) async {
    // Strictly verify if vitals are from an active live BLE connection OR explicitly attached in this clinical session.
    // NEVER attach stale, disconnected, or ghost readings.
    final bool hasLiveVitals = IotVitalsService.instance.hasLiveConnectedVitals;
    final bool hasAttachedVitals = IotVitalsService.instance.isSessionAttached &&
        IotVitalsService.instance.latestReading != null &&
        IotVitalsService.instance.latestReading!.heartRate > 40 &&
        IotVitalsService.instance.latestReading!.spo2 > 70;

    final validVitals = (hasLiveVitals || hasAttachedVitals)
        ? IotVitalsService.instance.latestReading
        : null;

    debugPrint(
      '[SkinTriageRepo] 100% Offline Edge Report Generator Active: Instant 0-second deterministic synthesis. Active Vitals Attached: ${validVitals != null}',
    );
    return OnDeviceTriageSynthesisEngine.instance.synthesizeTriageSummary(
      skinAnalysis: skinAnalysis,
      symptoms: symptoms,
      medication: medication,
      drugSafetyDetails: drugSafetyDetails,
      vitals: validVitals,
    );
  }

  @override
  Future<void> saveTriageSummary(TriageSummaryEntity summary) async {
    try {
      final docData = Map<String, dynamic>.from(summary.toJson());

      // FYP Core Constraint: ZERO FIREBASE STORAGE BILLING ($0 COST)
      // Images remain strictly on local mobile device storage.
      // Firestore stores clinical metadata, timestamp, and hasLocalMedia: true.
      docData['id'] = summary.id;
      docData['hasLocalMedia'] = true;
      docData['storageMode'] = 'on_device_local';
      docData['timestamp'] = FieldValue.serverTimestamp();
      docData['createdAt'] = summary.createdAt.toIso8601String();
      docData['syncedAt'] = DateTime.now().toIso8601String();
      docData['patientName'] = PatientProfileService.profile.name;
      docData['patientAge'] = PatientProfileService.profile.age;
      docData['patientGender'] = PatientProfileService.profile.gender;
      docData['conditionName'] = summary.skinAnalysis.conditionName;
      docData['friendlyName'] = summary.skinAnalysis.friendlyNameEn.isNotEmpty
          ? summary.skinAnalysis.friendlyNameEn
          : (summary.skinAnalysis.taxonomy.plainVernacularEn.isNotEmpty
              ? summary.skinAnalysis.taxonomy.plainVernacularEn
              : summary.skinAnalysis.conditionName);
      docData['confidence'] = summary.skinAnalysis.confidence;
      docData['riskLevel'] = summary.riskLevel;
      docData['status'] = 'Pending Review';
      docData['symptoms'] = summary.symptoms;
      docData['medication'] = summary.medication;
      docData['diagnosticSynthesis'] = summary.diagnosticSynthesisEn.isNotEmpty
          ? summary.diagnosticSynthesisEn
          : summary.diagnosticSynthesis;
      docData['clinicalObservations'] = summary.clinicalObservations;
      docData['protocolRecommendations'] = summary.protocolRecommendationsEn.isNotEmpty
          ? summary.protocolRecommendationsEn
          : summary.protocolRecommendations;

      // Ensure local filesystem image paths are stripped from cloud storage payloads
      if (docData['skinAnalysis'] is Map) {
        final analysisMap =
            Map<String, dynamic>.from(docData['skinAnalysis'] as Map);
        analysisMap.remove('imagePath');
        docData['skinAnalysis'] = analysisMap;
      }

      // Attach IoT vitals telemetry ONLY if validly attached in this session or live
      final bool hasLiveVitals = IotVitalsService.instance.hasLiveConnectedVitals;
      final bool hasAttachedVitals = IotVitalsService.instance.isSessionAttached &&
          IotVitalsService.instance.latestReading != null;
      if (hasLiveVitals || hasAttachedVitals) {
        final vitals = IotVitalsService.instance.latestReading;
        if (vitals != null && (vitals.heartRate > 40 || vitals.spo2 > 70)) {
          docData['vitals'] = {
            'heartRate': vitals.heartRate,
            'spo2': vitals.spo2,
            'temperatureCelsius': vitals.temperatureCelsius,
            'perfusionIndex': vitals.perfusionIndex,
            'timestamp': vitals.timestamp.toIso8601String(),
          };
        }
      }

      // Save to primary collection with merge: true (1 scan = 1 record)
      await _firestore
          .collection('skin_triage_reports')
          .doc(summary.id)
          .set(docData, SetOptions(merge: true));

      debugPrint(
        '[SkinTriageRepo] Successfully saved triage report #${summary.id} to Firestore (Zero-cost offline-first sync).',
      );
    } catch (e, stack) {
      debugPrint(
        '[SkinTriageRepo] ERROR saving triage report #${summary.id} to Firestore: $e\n$stack',
      );
    }
  }

  @override
  Future<void> saveSkinScanEncounter({
    required String scanId,
    required SkinAnalysisEntity skinAnalysis,
    String? anatomicalLocation,
    String? lesionTag,
    String? symptoms,
    String? medication,
  }) async {
    try {
      final now = DateTime.now();
      final bool hasLiveVitals = IotVitalsService.instance.hasLiveConnectedVitals;
      final bool hasAttachedVitals = IotVitalsService.instance.isSessionAttached &&
          IotVitalsService.instance.latestReading != null;
      final latestVitals = (hasLiveVitals || hasAttachedVitals)
          ? IotVitalsService.instance.latestReading
          : null;
      final bool hasValidVitals = latestVitals != null &&
          (latestVitals.heartRate > 40 || latestVitals.spo2 > 70);

      Map<String, dynamic>? vitalsMap;
      if (hasValidVitals) {
        vitalsMap = {
          'heartRate': latestVitals.heartRate,
          'spo2': latestVitals.spo2,
          'temperatureCelsius': latestVitals.temperatureCelsius,
          'perfusionIndex': latestVitals.perfusionIndex,
          'timestamp': latestVitals.timestamp.toIso8601String(),
        };
      }

      final friendlyName = skinAnalysis.friendlyNameEn.isNotEmpty
          ? skinAnalysis.friendlyNameEn
          : (skinAnalysis.taxonomy.plainVernacularEn.isNotEmpty
              ? skinAnalysis.taxonomy.plainVernacularEn
              : skinAnalysis.conditionName);

      final topPredictionsList = skinAnalysis.topPredictions.map((p) {
        return {
          'conditionName': p.conditionName,
          'confidencePercentage': p.confidencePercentage,
          'riskLevel': p.riskLevel,
        };
      }).toList();

      final initialRecommendations = <String>[];
      if (skinAnalysis.explanation != null &&
          skinAnalysis.explanation!.isNotEmpty) {
        initialRecommendations.add(skinAnalysis.explanation!);
      }
      if (skinAnalysis.isHighRisk) {
        initialRecommendations.add(
          'High-risk presentation: urgent clinical examination by a certified dermatologist is strongly recommended.',
        );
      } else {
        initialRecommendations.add(
          'Low/moderate presentation: continue routine skin self-exams using the ABCDE guidelines.',
        );
      }

      final docData = <String, dynamic>{
        'id': scanId,
        'timestamp': FieldValue.serverTimestamp(),
        'createdAt': now.toIso8601String(),
        'syncedAt': now.toIso8601String(),
        'patientName': PatientProfileService.profile.name,
        'patientAge': PatientProfileService.profile.age,
        'patientGender': PatientProfileService.profile.gender,
        'conditionName': skinAnalysis.conditionName,
        'friendlyName': friendlyName,
        'confidence': skinAnalysis.confidence,
        'riskLevel': skinAnalysis.effectiveRiskLevel,
        'status': 'Pending Review',
        'hasLocalMedia': true,
        'storageMode': 'on_device_local',
        'anatomicalLocation': anatomicalLocation ?? 'Not specified',
        'lesionTag': lesionTag ?? '',
        'symptoms': symptoms != null && symptoms.trim().isNotEmpty
            ? symptoms.trim()
            : 'Initial lesion screening completed',
        'medication': medication != null && medication.trim().isNotEmpty
            ? medication.trim()
            : null,
        'diagnosticSynthesis': skinAnalysis.explanation ??
            'On-device MediScanAI neural inference completed with ${(skinAnalysis.confidence * 100).toStringAsFixed(1)}% certainty.',
        'clinicalObservations': <String>[
          'Presentation: ${skinAnalysis.conditionName}',
          'AI Confidence: ${(skinAnalysis.confidence * 100).toStringAsFixed(1)}%',
          'Urgency Assessment: ${skinAnalysis.urgencyTagEn}',
        ],
        'protocolRecommendations': initialRecommendations,
        'skinAnalysis': {
          'conditionName': skinAnalysis.conditionName,
          'friendlyNameEn': friendlyName,
          'confidence': skinAnalysis.confidence,
          'riskLevel': skinAnalysis.effectiveRiskLevel,
          'isHighRisk': skinAnalysis.isHighRisk,
          'topPredictions': topPredictionsList,
          'rawProbabilities': skinAnalysis.rawProbabilities,
        },
      };

      if (vitalsMap != null) {
        docData['vitals'] = vitalsMap;
      }

      // Write to skin_triage_reports collection (1 scan = 1 record)
      await _firestore
          .collection('skin_triage_reports')
          .doc(scanId)
          .set(docData, SetOptions(merge: true));

      debugPrint(
        '[SkinTriageRepo] Successfully saved initial scan #$scanId to Firestore skin_triage_reports (Zero-cost offline-first sync).',
      );
    } catch (e, stack) {
      debugPrint(
        '[SkinTriageRepo] ERROR saving scan #$scanId to Firestore: $e\n$stack',
      );
    }
  }
}
