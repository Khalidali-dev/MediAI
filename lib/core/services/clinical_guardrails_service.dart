import '../models/iot_vitals_model.dart';

/// Clinical Guardrails Evaluation Result.
///
/// Implements safe triage classification:
/// The system DOES NOT diagnose systemic conditions (such as sepsis, bacteremia, shock, or anaphylaxis);
/// instead, it cross-references visual lesion severity with acute vital anomalies
/// to strictly "flag possible systemic distress for urgent clinical referral."
class SystemicDistressEvaluation {
  /// Whether acute anomalies cross-referenced with lesion severity require urgent clinical escalation.
  final bool isSystemicDistressFlagged;

  /// Clinical referral title in English.
  final String referralTitleEn;

  /// Clinical referral title in Urdu.
  final String referralTitleUr;

  /// Detailed clinical explanation in English.
  final String referralRationaleEn;

  /// Detailed clinical explanation in Urdu.
  final String referralRationaleUr;

  /// Specific acute vital triggers detected.
  final List<String> vitalTriggers;

  /// Dermatological risk factors identified.
  final List<String> dermatologicalRiskFactors;

  /// Explicit medical disclaimer confirming safe guardrail boundaries.
  final String guardrailDisclaimerEn;
  final String guardrailDisclaimerUr;

  const SystemicDistressEvaluation({
    required this.isSystemicDistressFlagged,
    required this.referralTitleEn,
    required this.referralTitleUr,
    required this.referralRationaleEn,
    required this.referralRationaleUr,
    required this.vitalTriggers,
    required this.dermatologicalRiskFactors,
    this.guardrailDisclaimerEn =
        'SAFE CLINICAL GUARDRAIL: DermEdge does not diagnose systemic conditions (e.g. sepsis or anaphylaxis). '
        'Visual lesion severity cross-referenced with acute vital anomalies strictly flags possible systemic distress for immediate hospital/physician referral.',
    this.guardrailDisclaimerUr =
        'طبی حفاظتی رہنمائی: ڈرم ایج نظامی بیماریوں (جیسے سیپسس یا اینافلیکسس) کی تشخیص نہیں کرتا، بلکہ '
        'جلدی زخم کے ساتھ جسمانی وائٹلز کی سنگین خرابی پر صرف فوری ہسپتال ریفرل تجویز کرتا ہے۔',
  });

  static const SystemicDistressEvaluation normal = SystemicDistressEvaluation(
    isSystemicDistressFlagged: false,
    referralTitleEn: 'Vitals Stable / Low Systemic Risk',
    referralTitleUr: 'جسمانی کیفیات معمول کے مطابق',
    referralRationaleEn:
        'Biosensor vitals are within safe homeostatic ranges for localized dermatological presentation.',
    referralRationaleUr:
        'بائیو سینسر وائٹلز محفوظ حدود میں ہیں اور کسی فوری خطرے کی نشاندہی نہیں کرتے۔',
    vitalTriggers: [],
    dermatologicalRiskFactors: [],
  );
}

/// Service implementing safe clinical guardrails for multi-modal biosensor telemetry
/// (Biometric scanner streaming PPG and Contactless IR Skin Temperature).
class ClinicalGuardrailsService {
  ClinicalGuardrailsService._();

  /// Critical vital thresholds for acute anomaly detection:
  /// - Peripheral Skin Temp (Optical Finger Sensor):
  ///   * Extreme Peripheral Hypothermia: < 28.0 C
  ///   * Normal Peripheral Baseline: 29.5 C - 36.2 C
  ///   * Elevated Peripheral Temp (Fever): > 36.5 C
  /// - PPG Heart Rate: Severe Tachycardia > 115 bpm or Bradycardia <= 50 bpm
  /// - PPG SpO2: Critical Hypoxia < 92%
  static const double peripheralFeverThresholdCelsius = 36.5;
  static const double peripheralHypothermiaThresholdCelsius = 28.0;
  static const double minValidPeripheralTempCelsius = 25.0;
  static const int tachycardiaThresholdBpm = 115;
  static const int bradycardiaThresholdBpm = 50;
  static const int hypoxiaThresholdSpo2 = 92;

  // Peripheral / Fingertip Skin Temperature Ranges (°C)
  static bool isPeripheralHypothermia(double temp) =>
      temp > minValidPeripheralTempCelsius && temp < peripheralHypothermiaThresholdCelsius;
  static bool isNormalPeripheralTemp(double temp) =>
      temp >= 29.5 && temp <= 36.2;
  static bool isElevatedPeripheralTemp(double temp) =>
      temp > peripheralFeverThresholdCelsius;

  /// Acute inflammatory or purpuric rash signatures indicating high vulnerability to systemic involvement:
  static const List<String> _severeLesionKeywords = [
    'cellulitis',
    'bacterial infection',
    'impetigo',
    'bullous',
    'blister',
    'exanthems',
    'drug eruptions',
    'systemic disease',
    'vasculitis',
    'purpura',
    'purpuric',
    'lupus',
    'melanoma',
    'malignant',
  ];

  /// Cross-references visual lesion severity with acute vital anomalies.
  /// 
  /// Strictly adheres to clinical guardrails: does not diagnose systemic conditions,
  /// but flags possible systemic distress for urgent clinical referral.
  static SystemicDistressEvaluation evaluate({
    required String conditionName,
    required bool isHighRiskLesion,
    double lesionConfidence = 0.5,
    IotVitalsReading? vitals,
  }) {
    if (vitals == null) {
      return SystemicDistressEvaluation.normal;
    }

    // Physiological Sanity Guard:
    // If vitals are missing, zero, or physically impossible (<= 40 BPM or <= 70% SpO2),
    // DO NOT flag medical bradycardia or hypoxia. Evaluate ONLY the dermatological presentation.
    final bool hasValidVitals = vitals.heartRate > 40 && vitals.spo2 > 70;
    if (!hasValidVitals) {
      return SystemicDistressEvaluation.normal;
    }

    final List<String> vitalTriggers = [];
    final List<String> dermRisks = [];

    // 1. Analyze Peripheral Body Temperature (Optical Finger Sensor)
    final temp = vitals.temperatureCelsius;
    if (isElevatedPeripheralTemp(temp)) {
      vitalTriggers.add(
        'Elevated Peripheral Temp / بخار (${temp.toStringAsFixed(1)}°C / ${vitals.temperatureFahrenheit.toStringAsFixed(1)}°F)',
      );
    } else if (isPeripheralHypothermia(temp)) {
      vitalTriggers.add(
        'Severe Peripheral Hypothermia / شدید سرد جسمانی درجہ حرارت (${temp.toStringAsFixed(1)}°C)',
      );
    }

    // 2. Analyze Heart Rate
    final hr = vitals.heartRate;
    if (hr >= tachycardiaThresholdBpm) {
      vitalTriggers.add(
        'Severe Tachycardia / تیز نبض ($hr bpm)',
      );
    } else if (hr < bradycardiaThresholdBpm) {
      vitalTriggers.add(
        'Severe Bradycardia / سست نبض ($hr bpm)',
      );
    }

    // 3. Analyze Oxygen Saturation (SpO2)
    final spo2 = vitals.spo2;
    if (spo2 < 90) {
      vitalTriggers.add(
        'Critical Hypoxia / آکسیجن کی شدید کمی ($spo2% SpO2)',
      );
    }


    // 5. Evaluate Visual Lesion Severity (Inflammatory & Purpuric Rash Signatures)
    final condLower = conditionName.toLowerCase();
    bool hasSevereDermRisk = isHighRiskLesion;
    for (final kw in _severeLesionKeywords) {
      if (condLower.contains(kw)) {
        hasSevereDermRisk = true;
        dermRisks.add(conditionName);
        break;
      }
    }

    // Guardrail Trigger Condition:
    // If acute inflammatory or purpuric rash signatures coincide with abnormal physiological vitals
    // (e.g., Heart Rate > 115 bpm, SpO2 < 92%, or Temp > 38.5°C), immediately escalate triage status.
    final bool hasAcuteVitals = vitalTriggers.isNotEmpty;
    final bool shouldFlag = hasAcuteVitals &&
        (hasSevereDermRisk || vitalTriggers.length >= 2 || spo2 <= hypoxiaThresholdSpo2);

    if (!shouldFlag) {
      return SystemicDistressEvaluation.normal;
    }

    const referralTitleEn =
        'Possible Systemic Distress Flagged (Urgent Hospital Referral Required)';
    const referralTitleUr =
        'ممکنہ جسمانی خرابی (فوری طور پر ہسپتال سے رجوع کریں)';

    final bufferEn = StringBuffer()
      ..writeln('Systemic distress guardrail triggered due to acute biosensor telemetry anomalies co-occurring with dermatological presentation:')
      ..writeln('• Lesion Presentation: $conditionName (Confidence: ${(lesionConfidence * 100).toStringAsFixed(1)}%)')
      ..writeln('• Hemodynamic Anomalies: ${vitalTriggers.join(", ")}')
      ..writeln('Action Required: Do not rely solely on topical treatment. Transfer patient for prompt hospital/physician evaluation to assess potential systemic compromise.');

    final bufferUr = StringBuffer()
      ..writeln('بائیو سینسر وائٹلز میں غیر معمولی تبدیلیوں اور جلدی زخم کی علامات کے ملاپ پر الرٹ:')
      ..writeln('• جلدی کیفیت: $conditionName')
      ..writeln('• غیر معمولی وائٹلز: ${vitalTriggers.join("، ")}')
      ..writeln('فوری اقدام: صرف مرہم یا گھریلو علاج پر انحصار نہ کریں۔ مریض کو فوری طور پر قریبی ہسپتال یا معالج کے پاس لے جائیں۔');

    return SystemicDistressEvaluation(
      isSystemicDistressFlagged: true,
      referralTitleEn: referralTitleEn,
      referralTitleUr: referralTitleUr,
      referralRationaleEn: bufferEn.toString().trim(),
      referralRationaleUr: bufferUr.toString().trim(),
      vitalTriggers: vitalTriggers,
      dermatologicalRiskFactors: dermRisks.isEmpty ? [conditionName] : dermRisks,
    );
  }
}
