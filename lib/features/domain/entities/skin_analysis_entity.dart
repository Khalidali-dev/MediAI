class SkinAnalysisEntity {
  final String conditionName;
  final double confidence;
  final Map<String, double> rawProbabilities;
  final bool isHighRisk;
  final String imagePath;

  final String? explanation;

  Map<String, double> get differentialDiagnoses => rawProbabilities;

  const SkinAnalysisEntity({
    required this.conditionName,
    required this.confidence,
    required this.rawProbabilities,
    required this.isHighRisk,
    required this.imagePath,
    this.explanation,
  });

  Map<String, dynamic> toJson() {
    return {
      'conditionName': conditionName,
      'confidence': confidence,
      'rawProbabilities': rawProbabilities,
      'isHighRisk': isHighRisk,
      'imagePath': imagePath,
      if (explanation != null) 'explanation': explanation,
    };
  }

  factory SkinAnalysisEntity.fromJson(Map<String, dynamic> json) {
    return SkinAnalysisEntity(
      conditionName: json['conditionName'] as String? ?? 'Unknown',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      rawProbabilities:
          (json['rawProbabilities'] as Map<String, dynamic>?)?.map(
            (k, v) => MapEntry(k, (v as num).toDouble()),
          ) ??
          {},
      isHighRisk: json['isHighRisk'] as bool? ?? false,
      imagePath: json['imagePath'] as String? ?? '',
      explanation: json['explanation'] as String?,
    );
  }
}
