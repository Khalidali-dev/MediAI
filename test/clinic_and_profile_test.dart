import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanai/core/models/clinic_recommendation_model.dart';
import 'package:mediscanai/core/models/patient_profile_model.dart';
import 'package:mediscanai/core/models/scan_record_model.dart';
import 'package:mediscanai/core/services/clinic_locator_service.dart';
import 'package:mediscanai/core/services/patient_profile_service.dart';
import 'package:mediscanai/features/domain/domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PatientProfile Tests', () {
    test('serialization and copyWith work as expected', () {
      const profile = PatientProfile(
        name: 'Fatima Zahra',
        age: '29',
        fitzpatrickType: 'Type IV',
        city: 'Lahore',
      );

      final map = profile.toMap();
      final fromMap = PatientProfile.fromMap(map);
      expect(fromMap.name, 'Fatima Zahra');
      expect(fromMap.age, '29');
      expect(fromMap.fitzpatrickType, 'Type IV');
      expect(fromMap.city, 'Lahore');
      expect(fromMap, profile);

      final updated = profile.copyWith(city: 'Islamabad');
      expect(updated.city, 'Islamabad');
      expect(updated.name, 'Fatima Zahra');
    });

    test('PatientProfileService updates ValueNotifier reactively', () async {
      SharedPreferences.setMockInitialValues({});
      await PatientProfileService.init();

      expect(PatientProfileService.currentProfile.value.name, 'Clinical Patient');

      const updated = PatientProfile(
        name: 'Dr. Tariq',
        age: '45',
        fitzpatrickType: 'Type II',
        city: 'Karachi',
      );

      await PatientProfileService.saveProfile(updated);

      expect(PatientProfileService.currentProfile.value, updated);
      expect(PatientProfileService.profile.city, 'Karachi');
    });
  });

  group('ClinicRecommendation & Locator Tests', () {
    test('ClinicRecommendation serialization works', () {
      const clinic = ClinicRecommendation(
        id: 'clinic_test',
        name: 'Test Hospital Dermatology',
        specialty: 'Clinical Dermatology',
        address: 'Test Road, Karachi',
        city: 'Karachi',
        rating: 4.8,
        contactNumber: '+92211234567',
        latitude: 24.89,
        longitude: 67.07,
        mapsUrl: 'https://maps.google.com/?q=24.89,67.07',
        distanceKm: 2.4,
      );

      final map = clinic.toMap();
      final restored = ClinicRecommendation.fromMap(map);
      expect(restored.id, 'clinic_test');
      expect(restored.name, 'Test Hospital Dermatology');
      expect(restored.city, 'Karachi');
      expect(restored.phone, '+92211234567');
      expect(restored.rating, 4.8);
      expect(restored.latitude, 24.89);
      expect(restored.distanceKm, 2.4);
      expect(restored, clinic);
    });

    test('ClinicLocatorService parses live Overpass elements and sorts by distance', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'elements': [
                    {
                      'type': 'node',
                      'id': 101,
                      'lat': 31.4400,
                      'lon': 73.0900,
                      'tags': {
                        'name': 'District Health Complex',
                        'amenity': 'hospital',
                        'addr:street': 'Civil Lines',
                        'addr:city': 'Faisalabad',
                        'phone': '+92419200000',
                      },
                    },
                    {
                      'type': 'node',
                      'id': 102,
                      'lat': 31.4295,
                      'lon': 73.0789,
                      'tags': {
                        'name': 'City Specialist Clinic',
                        'amenity': 'clinic',
                        'addr:street': 'Jail Road',
                        'addr:city': 'Faisalabad',
                      },
                    },
                  ],
                },
              ),
            );
          },
        ),
      );

      final results = await ClinicLocatorService.getNearbyClinics(
        31.4290,
        73.0784,
        dioClient: dio,
      );

      expect(results.length, 2);
      expect(results.first.name, 'City Specialist Clinic');
      expect(results.first.distanceKm, isNotNull);
      expect(results.last.name, 'District Health Complex');
      expect(results.first.distanceKm! <= results.last.distanceKm!, true);
      expect(results.last.phone, '+92419200000');
      expect(results.first.phone, '');
    });

    test('ScanRecord includes recommendedClinics', () {
      const clinic = ClinicRecommendation(
        id: 'c1',
        name: 'Clinic A',
        specialty: 'Dermatology',
        address: 'Road A',
        city: 'Faisalabad',
        rating: 4.7,
        contactNumber: '123',
        latitude: 24.0,
        longitude: 67.0,
        mapsUrl: 'https://maps.google.com',
        distanceKm: 1.5,
      );

      final record = ScanRecord(
        id: 'scan_001',
        dateTime: DateTime(2026, 9, 25),
        lesionName: 'Melanocytic Nevus',
        riskLevel: 'Low',
        confidenceScore: 0.95,
        thumbnailPath: '/path/to/img.png',
        clinicalRecommendations: ['Observation'],
        recommendedClinics: [clinic],
      );

      final map = record.toMap();
      final restored = ScanRecord.fromMap(map);
      expect(restored.recommendedClinics.length, 1);
      expect(restored.recommendedClinics.first.id, 'c1');
      expect(restored.recommendedClinics.first.distanceKm, 1.5);
    });

    test('TriageSummaryEntity includes recommendedClinics', () {
      const clinic = ClinicRecommendation(
        id: 'c2',
        name: 'Clinic B',
        specialty: 'Dermatology',
        address: 'Road B',
        city: 'Lahore',
        rating: 4.9,
        contactNumber: '456',
        latitude: 31.0,
        longitude: 74.0,
        mapsUrl: 'https://maps.google.com',
        distanceKm: 3.2,
      );

      final summary = TriageSummaryEntity(
        id: 'TR-123',
        skinAnalysis: const SkinAnalysisEntity(
          conditionName: 'Seborrheic Keratosis',
          confidence: 0.91,
          rawProbabilities: {'Seborrheic Keratosis': 0.91},
          isHighRisk: false,
          imagePath: '/path/lesion.jpg',
        ),
        symptoms: 'Mild itching',
        riskLevel: 'Low',
        createdAt: DateTime(2026, 9, 25),
        recommendedClinics: [clinic],
      );

      final map = summary.toJson();
      final restored = TriageSummaryEntity.fromJson(map);
      expect(restored.recommendedClinics.length, 1);
      expect(restored.recommendedClinics.first.name, 'Clinic B');
      expect(restored.recommendedClinics.first.distanceKm, 3.2);
    });
  });
}
