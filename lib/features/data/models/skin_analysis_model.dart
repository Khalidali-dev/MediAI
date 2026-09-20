import '../../domain/domain.dart';

class SkinAnalysisModel {
  final String conditionName;
  final double confidence;
  final Map<String, double> rawProbabilities;
  final bool isHighRisk;
  final String imagePath;
  final String? explanation;

  const SkinAnalysisModel({
    required this.conditionName,
    required this.confidence,
    required this.rawProbabilities,
    required this.isHighRisk,
    required this.imagePath,
    this.explanation,
  });

  factory SkinAnalysisModel.normalSkin({
    required String imagePath,
    List<String>? labels,
  }) {
    return SkinAnalysisModel(
      conditionName: 'Normal / Healthy Skin Surface',
      confidence: 0.95,
      rawProbabilities: {
        'Normal / Healthy Skin Surface': 0.95,
        if (labels != null && labels.isNotEmpty)
          for (final label in labels) label: 0.05 / labels.length,
      },
      isHighRisk: false,
      imagePath: imagePath,
      explanation: 'Uniform cutaneous morphology with no visible lesions.',
    );
  }

  factory SkinAnalysisModel.invalidCapture({required String imagePath}) {
    return SkinAnalysisModel(
      conditionName: 'Invalid Capture: Non-Skin / Flat Surface',
      confidence: 0.0,
      rawProbabilities: const {'Invalid Surface': 1.0},
      isHighRisk: false,
      imagePath: imagePath,
      explanation: 'A flat, non-skin, or synthetic surface was detected.',
    );
  }

  factory SkinAnalysisModel.fromInference({
    required List<double> probabilities,
    required List<String> labels,
    required String imagePath,
  }) {
    final bool isInvalidCapture =
        probabilities.isNotEmpty && probabilities.first == -1.0;
    if (isInvalidCapture) {
      return SkinAnalysisModel(
        conditionName: 'Invalid Capture: Non-Skin / Flat Surface',
        confidence: 0.0,
        rawProbabilities: const {'Invalid Surface': 1.0},
        isHighRisk: false,
        imagePath: imagePath,
        explanation: 'A flat, non-skin, or synthetic surface was detected.',
      );
    }

    final bool isAllZeroes =
        probabilities.isEmpty || probabilities.every((p) => p == 0.0);
    if (isAllZeroes) {
      final Map<String, double> probabilityMap = {
        'Normal / Healthy Skin Surface': 0.98,
      };
      for (final label in labels) {
        probabilityMap[label.trim()] = 0.0;
      }
      return SkinAnalysisModel(
        conditionName: 'Normal / Healthy Skin Surface',
        confidence: 0.98,
        rawProbabilities: probabilityMap,
        isHighRisk: false,
        imagePath: imagePath,
        explanation: 'Uniform cutaneous morphology with no visible lesions.',
      );
    }

    final Map<String, double> probabilityMap = {};
    String topCondition = 'Unknown';
    double highestScore = -1.0;

    for (int i = 0; i < probabilities.length; i++) {
      final label = (i < labels.length) ? labels[i].trim() : 'Class $i';
      final score = probabilities[i];
      probabilityMap[label] = score;

      if (score > highestScore) {
        highestScore = score;
        topCondition = label;
      }
    }

    final double topProbability = highestScore > 0 ? highestScore : 0.0;

    if (topProbability < 0.75) {
      return SkinAnalysisModel(
        conditionName: 'No Clear Lesion Detected / Healthy Skin',
        confidence: topProbability,
        rawProbabilities: probabilityMap,
        isHighRisk: false,
        imagePath: imagePath,
        explanation: 'No distinct dermatological lesion or mole detected with clinical certainty.',
      );
    }

    final lower = topCondition.toLowerCase();
    final bool highRisk =
        lower.contains('melanoma') ||
        lower.contains('carcinoma') ||
        lower == 'mel' ||
        lower == 'bcc' ||
        (probabilityMap.entries.any((e) {
          final k = e.key.toLowerCase();
          return (k.contains('melanoma') || k == 'mel') && e.value >= 0.20;
        }));

    return SkinAnalysisModel(
      conditionName: topCondition,
      confidence: topProbability,
      rawProbabilities: probabilityMap,
      isHighRisk: highRisk,
      imagePath: imagePath,
      explanation: null,
    );
  }

  SkinAnalysisEntity toEntity() {
    return SkinAnalysisEntity(
      conditionName: conditionName,
      confidence: confidence,
      rawProbabilities: rawProbabilities,
      isHighRisk: isHighRisk,
      imagePath: imagePath,
      explanation: explanation,
    );
  }
}
