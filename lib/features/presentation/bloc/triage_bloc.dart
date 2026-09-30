import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/clinic_recommendation_model.dart';
import '../../../core/models/scan_record_model.dart';
import '../../../core/services/clinic_locator_service.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/scan_history_storage.dart';
import '../../data/data.dart';
import '../../domain/domain.dart';
import 'triage_event.dart';
import 'triage_state.dart';

class TriageBloc extends Bloc<TriageEvent, TriageState> {
  final ISkinTriageRepository repository;
  final SkinTfliteDatasource _skinDatasource;

  SkinAnalysisEntity? _currentSkinAnalysis;
  SkinVerificationResult? _currentVerificationResult;
  Uint8List? _cachedModelBytes;
  List<String>? _cachedLabels;
  String? _currentScanRecordId;

  TriageBloc({required this.repository, SkinTfliteDatasource? skinDatasource})
    : _skinDatasource = skinDatasource ?? SkinTfliteDatasource(),
      super(const TriageInitial()) {
    on<PickAndAnalyzeImage>(_onPickAndAnalyzeImage);
    on<SubmitFullTriage>(_onSubmitFullTriage);
    on<ResetTriage>(_onResetTriage);
  }

  Future<void> _onPickAndAnalyzeImage(
    PickAndAnalyzeImage event,
    Emitter<TriageState> emit,
  ) async {
    emit(TriageVerifyingSkin(imagePath: event.imagePath));

    try {
      final imageFile = File(event.imagePath);
      if (!await imageFile.exists()) {
        emit(
          const TriageFailure(
            message: 'Lesion image file could not be found on device.',
          ),
        );
        return;
      }

      final imageBytes = await imageFile.readAsBytes();

      final verification = await repository.verifyHumanSkinImage(imageBytes);
      _currentVerificationResult = verification;

      if (!verification.isValidSkin) {
        _currentSkinAnalysis = SkinAnalysisEntity(
          conditionName:
              'Invalid Capture: Non-Skin / ${verification.detectedObject}',
          confidence: 0.0,
          rawProbabilities: {'Invalid Surface': 1.0},
          isHighRisk: false,
          imagePath: event.imagePath,
          explanation: verification.rejectionReasonEn,
        );

        emit(
          TriageSkinRejected(
            imagePath: event.imagePath,
            verificationResult: verification,
          ),
        );
        return;
      }

      emit(TriageAnalyzingSkin(imagePath: event.imagePath));

      _cachedModelBytes ??= await _skinDatasource.getModelBytes();
      _cachedLabels ??= await _skinDatasource.getLabels();

      final skinAnalysis = await repository.analyzeSkinLesion(
        imagePath: event.imagePath,
        modelBytes: _cachedModelBytes!,
        labels: _cachedLabels!,
      );

      _currentSkinAnalysis = skinAnalysis;
      final scanId = 'scan_${DateTime.now().millisecondsSinceEpoch}';
      _currentScanRecordId = scanId;

      final riskLevel = skinAnalysis.isHighRisk
          ? 'High'
          : (skinAnalysis.confidence > 0.65 ? 'Moderate' : 'Low');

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

      final pos = await LocationService.instance.getCurrentCoordinates();
      final nearbyList = pos != null
          ? await ClinicLocatorService.getNearbyClinics(
              pos.latitude,
              pos.longitude,
            )
          : const <ClinicRecommendation>[];
      final recommendedClinics = nearbyList.take(3).toList();

      await ScanHistoryStorage.saveScan(
        ScanRecord(
          id: scanId,
          dateTime: DateTime.now(),
          lesionName: skinAnalysis.conditionName,
          riskLevel: riskLevel,
          confidenceScore: skinAnalysis.confidence,
          thumbnailPath: event.imagePath,
          clinicalRecommendations: initialRecommendations,
          recommendedClinics: recommendedClinics,
        ),
      );

      emit(
        TriageSkinAnalyzed(
          skinAnalysis: skinAnalysis,
          verificationResult: verification,
        ),
      );
    } catch (e) {
      emit(
        TriageFailure(
          message: 'Dermatological analysis error: ${e.toString()}',
        ),
      );
    }
  }

  Future<void> _onSubmitFullTriage(
    SubmitFullTriage event,
    Emitter<TriageState> emit,
  ) async {
    if (_currentSkinAnalysis == null ||
        _currentSkinAnalysis!.conditionName.contains('Invalid Capture') ||
        (_currentVerificationResult != null &&
            !_currentVerificationResult!.isValidSkin)) {
      emit(
        const TriageFailure(
          message:
              'No valid skin lesion detected. Please capture a clear, close-up (2-3 cm) macro view of the skin spot.',
        ),
      );
      return;
    }

    emit(TriageGeneratingGenUi(skinAnalysis: _currentSkinAnalysis!));

    try {
      String? drugSafety;
      final med = event.medication?.trim();
      if (med != null && med.isNotEmpty) {
        drugSafety = await repository.fetchDrugSafetyInfo(med);
      }

      final summary = await repository.generateTriageSummary(
        skinAnalysis: _currentSkinAnalysis!,
        symptoms: event.symptoms.trim(),
        medication: med,
        drugSafetyDetails: drugSafety,
      );

      final pos = await LocationService.instance.getCurrentCoordinates();
      final nearbyList = pos != null
          ? await ClinicLocatorService.getNearbyClinics(
              pos.latitude,
              pos.longitude,
            )
          : const <ClinicRecommendation>[];
      final clinics = nearbyList.take(3).toList();

      final enrichedSummary = summary.copyWith(recommendedClinics: clinics);
      await repository.saveTriageSummary(enrichedSummary);

      if (_currentScanRecordId != null && _currentSkinAnalysis != null) {
        final synthesisRecs = <String>[];
        if (enrichedSummary.diagnosticSynthesisEn.isNotEmpty) {
          synthesisRecs.add(enrichedSummary.diagnosticSynthesisEn);
        }
        for (final item in enrichedSummary.protocolRecommendationsEn) {
          if (item.trim().isNotEmpty) synthesisRecs.add(item.trim());
        }
        if (synthesisRecs.isEmpty &&
            _currentSkinAnalysis!.explanation != null) {
          synthesisRecs.add(_currentSkinAnalysis!.explanation!);
        }

        final riskLevel = _currentSkinAnalysis!.isHighRisk
            ? 'High'
            : (_currentSkinAnalysis!.confidence > 0.65 ? 'Moderate' : 'Low');

        await ScanHistoryStorage.saveScan(
          ScanRecord(
            id: _currentScanRecordId!,
            dateTime: DateTime.now(),
            lesionName: _currentSkinAnalysis!.conditionName,
            riskLevel: riskLevel,
            confidenceScore: _currentSkinAnalysis!.confidence,
            thumbnailPath: _currentSkinAnalysis!.imagePath,
            clinicalRecommendations: synthesisRecs,
            recommendedClinics: clinics,
          ),
        );
      }

      emit(TriageSuccess(summary: enrichedSummary));
    } catch (e) {
      emit(
        TriageFailure(
          message: 'Clinical triage synthesis error: ${e.toString()}',
        ),
      );
    }
  }

  void _onResetTriage(ResetTriage event, Emitter<TriageState> emit) {
    _currentSkinAnalysis = null;
    _currentVerificationResult = null;
    _currentScanRecordId = null;
    emit(const TriageInitial());
  }
}
