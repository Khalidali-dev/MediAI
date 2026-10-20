import '../../../domain/domain.dart';

sealed class ClinicalSessionEvent {
  const ClinicalSessionEvent();
}

/// Attach stable vitals snapshot from the IoT Biometric Module
class AttachVitalsSnapshot extends ClinicalSessionEvent {
  final VitalsSnapshot vitals;
  const AttachVitalsSnapshot(this.vitals);
}

/// Attach dermatological vision scan from Skin Triage Module
class AttachSkinScanResult extends ClinicalSessionEvent {
  final SkinScanResult skinResult;
  const AttachSkinScanResult(this.skinResult);
}

/// Synthesize combined diagnostic report bridging vision AI with hemodynamic vitals
class SynthesizeUnifiedReport extends ClinicalSessionEvent {
  final String? symptoms;
  final String? medication;
  final TriageSummaryEntity? triageSummary;

  const SynthesizeUnifiedReport({
    this.symptoms,
    this.medication,
    this.triageSummary,
  });
}

/// Reset active session to clear state for next patient evaluation
class ResetClinicalSession extends ClinicalSessionEvent {
  const ResetClinicalSession();
}
