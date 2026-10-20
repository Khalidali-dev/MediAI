import '../../../core/services/drap_pharmacology_service.dart';

/// Offline Localized Pharmacology Datasource.
///
/// Standalone embedded database of Drug Regulatory Authority of Pakistan (DRAP)
/// approved over-the-counter (OTC) dermatological topicals and soothing formulations.
/// Replaces unstable external cloud APIs (e.g. OpenFDA) with deterministic local
/// brand and generic mappings, providing instant bilingual safe self-care guidance
/// without internet dependency.
class DrapPharmacologyDatasource {
  final DrapPharmacologyService _service;

  DrapPharmacologyDatasource({DrapPharmacologyService? service})
      : _service = service ?? DrapPharmacologyService.instance;

  /// Fetches DRAP safety information for a medication name (brand or generic).
  Future<String?> fetchDrugSafetyInfo(String medicationName) async {
    final clean = medicationName.trim();
    if (clean.isEmpty) return null;
    return _service.formatDrugSafetyGuidance(clean);
  }

  /// Fetches Urdu safety guidance for a medication.
  String? fetchDrugSafetyUrdu(String medicationName) {
    final clean = medicationName.trim();
    if (clean.isEmpty) return null;
    return _service.generateUrduDrugGuidance(clean);
  }

  /// Retrieves recommended DRAP topicals and soothing guidance for a diagnosed condition.
  ({String en, String ur}) getRecommendedTopicalsForCondition(String conditionName) {
    return _service.getRecommendedTopicalsForCondition(conditionName);
  }

  /// Finds raw DRAP medication item if present.
  DrapMedicationItem? findMedication(String name) => _service.findMedicationByName(name);
}
