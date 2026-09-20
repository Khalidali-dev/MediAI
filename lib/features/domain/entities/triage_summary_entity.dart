import 'skin_analysis_entity.dart';

class TriageSummaryEntity {
  final String id;
  final SkinAnalysisEntity skinAnalysis;
  final String symptoms;
  final String? medication;
  final String riskLevel;
  final String laymanTitleEn;
  final String laymanTitleUr;
  final String diagnosticSynthesisEn;
  final String diagnosticSynthesisUr;
  final List<String> clinicalObservations;
  final String? openFdaWarnings;
  final String? openFdaWarningsUr;
  final List<String> protocolRecommendationsEn;
  final List<String> protocolRecommendationsUr;
  final Map<String, dynamic>? a2uiPayload;
  final DateTime createdAt;

  String get diagnosticSynthesis => diagnosticSynthesisEn.isNotEmpty
      ? diagnosticSynthesisEn
      : diagnosticSynthesisUr;

  List<String> get protocolRecommendations =>
      protocolRecommendationsEn.isNotEmpty
      ? protocolRecommendationsEn
      : protocolRecommendationsUr;

  const TriageSummaryEntity({
    required this.id,
    required this.skinAnalysis,
    required this.symptoms,
    this.medication,
    required this.riskLevel,
    this.laymanTitleEn = '',
    this.laymanTitleUr = '',
    String? diagnosticSynthesisEn,
    this.diagnosticSynthesisUr = '',
    String? diagnosticSynthesis,
    this.clinicalObservations = const [],
    this.openFdaWarnings,
    this.openFdaWarningsUr,
    List<String>? protocolRecommendationsEn,
    this.protocolRecommendationsUr = const [],
    List<String>? protocolRecommendations,
    this.a2uiPayload,
    required this.createdAt,
  }) : diagnosticSynthesisEn =
           diagnosticSynthesisEn ?? diagnosticSynthesis ?? '',
       protocolRecommendationsEn =
           protocolRecommendationsEn ?? protocolRecommendations ?? const [];

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'skinAnalysis': skinAnalysis.toJson(),
      'symptoms': symptoms,
      'medication': medication,
      'riskLevel': riskLevel,
      'laymanTitleEn': laymanTitleEn,
      'laymanTitleUr': laymanTitleUr,
      'diagnosticSynthesisEn': diagnosticSynthesisEn,
      'diagnosticSynthesisUr': diagnosticSynthesisUr,
      'diagnosticSynthesis': diagnosticSynthesis,
      'clinicalObservations': clinicalObservations,
      'openFdaWarnings': openFdaWarnings,
      'openFdaWarningsUr': openFdaWarningsUr,
      'protocolRecommendationsEn': protocolRecommendationsEn,
      'protocolRecommendationsUr': protocolRecommendationsUr,
      'protocolRecommendations': protocolRecommendations,
      'a2uiPayload': a2uiPayload,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TriageSummaryEntity.fromJson(Map<String, dynamic> json) {
    final legacySynthesis = json['diagnosticSynthesis'] as String? ?? '';
    final synthesisEn =
        json['diagnosticSynthesisEn'] as String? ?? legacySynthesis;
    final synthesisUr = json['diagnosticSynthesisUr'] as String? ?? '';

    final legacyRecs =
        (json['protocolRecommendations'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final recsEn =
        (json['protocolRecommendationsEn'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        legacyRecs;
    final recsUr =
        (json['protocolRecommendationsUr'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];

    return TriageSummaryEntity(
      id: json['id'] as String? ?? '',
      skinAnalysis: SkinAnalysisEntity.fromJson(
        json['skinAnalysis'] as Map<String, dynamic>? ?? {},
      ),
      symptoms: json['symptoms'] as String? ?? '',
      medication: json['medication'] as String?,
      riskLevel: json['riskLevel'] as String? ?? 'Moderate',
      laymanTitleEn: json['laymanTitleEn'] as String? ?? '',
      laymanTitleUr: json['laymanTitleUr'] as String? ?? '',
      diagnosticSynthesisEn: synthesisEn,
      diagnosticSynthesisUr: synthesisUr,
      clinicalObservations:
          (json['clinicalObservations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      openFdaWarnings: json['openFdaWarnings'] as String?,
      openFdaWarningsUr: json['openFdaWarningsUr'] as String?,
      protocolRecommendationsEn: recsEn,
      protocolRecommendationsUr: recsUr,
      a2uiPayload: json['a2uiPayload'] as Map<String, dynamic>?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
