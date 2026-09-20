class LaymanTerm {
  final String technicalName;
  final String english;
  final String urdu;
  final String? patientNoteEn;
  final String? patientNoteUr;

  const LaymanTerm({
    required this.technicalName,
    required this.english,
    required this.urdu,
    this.patientNoteEn,
    this.patientNoteUr,
  });
}

class ClinicalTerminologyMapper {
  ClinicalTerminologyMapper._();

  static const List<LaymanTerm> _terms = [
    LaymanTerm(
      technicalName: 'Melanocytic nevi',
      english: 'Normal Mole / Birthmark',
      urdu: 'عام تل یا پیدائشی نشان',
      patientNoteEn: 'Common, benign cluster of pigmented skin cells.',
      patientNoteUr: 'جلد پر بننے والا عام اور بے ضرر خلیوں کا مجموعہ۔',
    ),
    LaymanTerm(
      technicalName: 'Actinic keratoses',
      english: 'Sun-Damaged Skin Patch (Pre-Cancerous)',
      urdu: 'دھوپ سے متاثرہ جلد کا داغ',
      patientNoteEn: 'Rough, scaly patch from long-term UV sun exposure.',
      patientNoteUr: 'دھوپ کے طویل اثرات سے بننے والی کھرری اور خشک جلد۔',
    ),
    LaymanTerm(
      technicalName: 'Basal cell carcinoma',
      english: 'Common Superficial Skin Lesion',
      urdu: 'جلد کی عام سطح پر بننے والا دانہ',
      patientNoteEn:
          'Slow-growing cutaneous lesion requiring medical evaluation.',
      patientNoteUr: 'جلد کی اوپری سطح پر آہستہ آہستہ بڑھنے والا دانہ جس کے معائنے کی ضرورت ہے۔',
    ),
    LaymanTerm(
      technicalName: 'Benign keratosis',
      english: 'Harmless Skin Growth',
      urdu: 'بے ضرر مسا یا ابھار',
      patientNoteEn:
          'Non-cancerous, warty growth that commonly appears with age.',
      patientNoteUr:
          'عمر کے ساتھ ابھرنے والا غیر مضر اور بے ضرر مسا یا جلد کا ابھار۔',
    ),
    LaymanTerm(
      technicalName: 'Melanoma',
      english: 'Critical Skin Pigment Irregularity',
      urdu: 'خطرناک جلدی تل یا داغ',
      patientNoteEn:
          'Urgent pigmented lesion requiring prompt specialist biopsy.',
      patientNoteUr: 'فوری توجہ طلب جلدی داغ جس کے طبی معائنے کی اشد ضرورت ہے۔',
    ),
    LaymanTerm(
      technicalName: 'Normal / Healthy Skin Surface',
      english: 'Healthy Normal Skin',
      urdu: 'بالکل صاف اور صحت مند جلد',
      patientNoteEn: 'Uniform cutaneous morphology with no visible lesions.',
      patientNoteUr: 'بغیر کسی داغ یا خامی کے بالکل ہموار اور صحت مند جلد۔',
    ),
    LaymanTerm(
      technicalName: 'No Clear Lesion Detected / Healthy Skin',
      english: 'No Clear Lesion Detected / Healthy Skin',
      urdu: 'کوئی واضح جلدی داغ یا تل نہیں ملا / صحت مند جلد',
      patientNoteEn: 'No distinct dermatological lesion or mole detected with clinical certainty.',
      patientNoteUr: 'طبی یقین کے ساتھ جلد پر کوئی نمایاں داغ، تل یا غیر معمولی ابھار نہیں دیکھا گیا۔',
    ),
    LaymanTerm(
      technicalName: 'Dermatofibroma',
      english: 'Firm Harmless Skin Bump',
      urdu: 'بے ضرر سخت جلدی دانہ',
      patientNoteEn: 'Harmless firm nodule, often appearing on limbs.',
      patientNoteUr: 'جلد میں بننے والا چھوٹا اور بے ضرر سخت ابھار۔',
    ),
    LaymanTerm(
      technicalName: 'Vascular lesions',
      english: 'Harmless Blood Vessel Mark',
      urdu: 'خون کی نالیوں کا بے ضرر نشان',
      patientNoteEn: 'Benign concentration of superficial capillaries.',
      patientNoteUr: 'سطحی خون کی باریک نالیوں کا بے ضرر سرخ یا نیلا نشان۔',
    ),
  ];

  static LaymanTerm mapToLayman(String technicalName) {
    final cleanInput = technicalName.trim().toLowerCase();

    for (final term in _terms) {
      if (term.technicalName.toLowerCase() == cleanInput) {
        return term;
      }
    }

    for (final term in _terms) {
      final termKey = term.technicalName.toLowerCase();
      if (cleanInput.contains(termKey) || termKey.contains(cleanInput)) {
        return term;
      }
    }

    if (cleanInput.contains('keratosis')) {
      return _terms.firstWhere((t) => t.technicalName == 'Benign keratosis');
    }
    if (cleanInput.contains('carcinoma')) {
      return _terms.firstWhere(
        (t) => t.technicalName == 'Basal cell carcinoma',
      );
    }
    if (cleanInput.contains('nevi') || cleanInput.contains('nevus')) {
      return _terms.firstWhere((t) => t.technicalName == 'Melanocytic nevi');
    }

    return LaymanTerm(
      technicalName: technicalName,
      english: technicalName,
      urdu: technicalName,
    );
  }

  static String getLaymanTitle(
    String technicalName, {
    required String languageCode,
  }) {
    final term = mapToLayman(technicalName);
    return languageCode == 'ur' ? term.urdu : term.english;
  }
}
