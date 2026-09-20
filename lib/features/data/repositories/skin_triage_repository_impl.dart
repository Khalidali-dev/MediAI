import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../domain/domain.dart';
import '../datasources/datasources.dart';

class SkinTriageRepositoryImpl implements ISkinTriageRepository {
  final SkinTfliteDatasource _skinDatasource;
  final OpenFdaDatasource _openFdaDatasource;
  final AiTriageDatasource _aiTriageDatasource;
  final FirebaseFirestore _firestore;

  SkinTriageRepositoryImpl({
    SkinTfliteDatasource? skinDatasource,
    OpenFdaDatasource? openFdaDatasource,
    AiTriageDatasource? aiTriageDatasource,
    FirebaseFirestore? firestore,
  }) : _skinDatasource = skinDatasource ?? SkinTfliteDatasource(),
       _openFdaDatasource = openFdaDatasource ?? OpenFdaDatasource(),
       _aiTriageDatasource = aiTriageDatasource ?? AiTriageDatasource(),
       _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  Future<SkinVerificationResult> verifyHumanSkinImage(
    Uint8List imageBytes,
  ) async {
    return await _aiTriageDatasource.verifyHumanSkinImage(imageBytes);
  }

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
    return await _openFdaDatasource.fetchDrugSafetyInfo(medicationName);
  }

  @override
  Future<TriageSummaryEntity> generateTriageSummary({
    required SkinAnalysisEntity skinAnalysis,
    required String symptoms,
    String? medication,
    String? drugSafetyDetails,
  }) async {
    return await _aiTriageDatasource.generateTriageSummary(
      skinAnalysis: skinAnalysis,
      symptoms: symptoms,
      medication: medication,
      drugSafetyDetails: drugSafetyDetails,
    );
  }

  @override
  Future<void> saveTriageSummary(TriageSummaryEntity summary) async {
    try {
      await _firestore
          .collection('skin_triage_reports')
          .doc(summary.id)
          .set(summary.toJson());
      debugPrint(
        '[SkinTriageRepo] Persisted triage report #${summary.id} to Firestore.',
      );
    } catch (e) {
      debugPrint(
        '[SkinTriageRepo] Firestore offline or unauthenticated note: $e',
      );
    }
  }
}
