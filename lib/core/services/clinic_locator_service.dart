import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/clinic_recommendation_model.dart';
import 'location_service.dart';

class ClinicLocatorService {
  ClinicLocatorService._();

  static final Dio _dio = Dio(
    BaseOptions(
      headers: {
        'User-Agent': 'MediAI/1.0 (Contact: healthcare-triage@mediai.org)',
      },
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
    ),
  );

  static Future<List<ClinicRecommendation>> getNearbyClinics(
    double lat,
    double lng, {
    double radiusMeters = 25000,
    Dio? dioClient,
  }) async {
    final client = dioClient ?? _dio;
    final radius = radiusMeters.toInt();
    final query = '''
[out:json][timeout:15];
(
  node["amenity"~"hospital|clinic|doctors"](around:$radius,$lat,$lng);
  way["amenity"~"hospital|clinic|doctors"](around:$radius,$lat,$lng);
);
out center tags;
''';

    dynamic data;
    try {
      final response = await client.post<dynamic>(
        'https://overpass-api.de/api/interpreter',
        data: 'data=${Uri.encodeQueryComponent(query)}',
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          responseType: ResponseType.json,
        ),
      );
      data = response.data;
    } catch (_) {
      try {
        final fallbackResponse = await client.get<dynamic>(
          'https://overpass.kumi.systems/api/interpreter',
          queryParameters: {'data': query},
          options: Options(responseType: ResponseType.json),
        );
        data = fallbackResponse.data;
      } catch (_) {
        return const [];
      }
    }

    if (data == null) return const [];

    Map<String, dynamic> jsonMap;
    if (data is Map<String, dynamic>) {
      jsonMap = data;
    } else if (data is String) {
      try {
        jsonMap = json.decode(data) as Map<String, dynamic>;
      } catch (_) {
        return const [];
      }
    } else {
      return const [];
    }

    final elements = jsonMap['elements'] as List<dynamic>?;
    if (elements == null || elements.isEmpty) return const [];

    final List<ClinicRecommendation> clinics = [];
    final Set<String> seenKeys = {};

    for (final raw in elements) {
      if (raw is! Map<String, dynamic>) continue;
      final tags = raw['tags'] as Map<String, dynamic>?;
      if (tags == null) continue;

      double? elementLat;
      double? elementLng;

      if (raw['lat'] != null && raw['lon'] != null) {
        elementLat = (raw['lat'] as num?)?.toDouble();
        elementLng = (raw['lon'] as num?)?.toDouble();
      } else if (raw['center'] is Map<String, dynamic>) {
        final center = raw['center'] as Map<String, dynamic>;
        elementLat = (center['lat'] as num?)?.toDouble();
        elementLng = (center['lon'] as num?)?.toDouble();
      }

      if (elementLat == null ||
          elementLng == null ||
          elementLat == 0.0 ||
          elementLng == 0.0) {
        continue;
      }

      final amenity = tags['amenity']?.toString().trim();
      final rawName = tags['name']?.toString().trim() ??
          tags['name:en']?.toString().trim() ??
          tags['name:ur']?.toString().trim();

      String name;
      if (rawName != null && rawName.isNotEmpty) {
        name = rawName;
      } else if (amenity != null && amenity.isNotEmpty) {
        name = amenity[0].toUpperCase() + amenity.substring(1);
      } else {
        continue;
      }

      final dedupeKey =
          '${name.toLowerCase()}_${elementLat.toStringAsFixed(3)}_${elementLng.toStringAsFixed(3)}';
      if (seenKeys.contains(dedupeKey)) continue;
      seenKeys.add(dedupeKey);

      final street = tags['addr:street']?.toString().trim();
      final cityTag = tags['addr:city']?.toString().trim() ??
          tags['addr:city:en']?.toString().trim();
      final district = tags['addr:district']?.toString().trim();
      final suburb = tags['addr:suburb']?.toString().trim();

      final addressParts = [
        if (street != null && street.isNotEmpty) street,
        if (suburb != null && suburb.isNotEmpty) suburb,
        if (district != null && district.isNotEmpty) district,
        if (cityTag != null && cityTag.isNotEmpty) cityTag,
      ];
      final address = addressParts.isNotEmpty
          ? addressParts.join(', ')
          : (cityTag ?? 'Local Healthcare Facility');

      final phone = tags['phone']?.toString().trim() ??
          tags['contact:phone']?.toString().trim() ??
          tags['contact:mobile']?.toString().trim() ??
          '';

      final specialtyTag = tags['healthcare:speciality']?.toString().trim() ??
          tags['speciality']?.toString().trim();

      final specialty = specialtyTag != null && specialtyTag.isNotEmpty
          ? specialtyTag
          : (amenity == 'hospital'
              ? 'Hospital / Medical Center'
              : (amenity == 'doctors'
                  ? 'Medical Clinic / Doctors'
                  : 'Clinic / Outpatient Care'));

      final distanceMeters = Geolocator.distanceBetween(
        lat,
        lng,
        elementLat,
        elementLng,
      );

      if (distanceMeters > radiusMeters) continue;

      final distanceKm =
          double.parse((distanceMeters / 1000.0).toStringAsFixed(1));
      final id = '${raw['type'] ?? 'facility'}_${raw['id']}';

      clinics.add(
        ClinicRecommendation(
          id: id,
          name: name,
          specialty: specialty,
          address: address,
          city: cityTag ?? '',
          rating: 4.6,
          contactNumber: phone,
          latitude: elementLat,
          longitude: elementLng,
          mapsUrl:
              'https://www.google.com/maps/search/?api=1&query=$elementLat,$elementLng',
          distanceKm: distanceKm,
        ),
      );
    }

    clinics.sort(
      (a, b) => (a.distanceKm ?? 0.0).compareTo(b.distanceKm ?? 0.0),
    );
    return clinics;
  }

  static Future<List<ClinicRecommendation>> getNearbyClinicsForDevice({
    double radiusMeters = 25000,
    Dio? dioClient,
  }) async {
    final pos = await LocationService.instance.getCurrentCoordinates();
    if (pos == null) return const [];
    return getNearbyClinics(
      pos.latitude,
      pos.longitude,
      radiusMeters: radiusMeters,
      dioClient: dioClient,
    );
  }

  static Future<bool> launchDirections({
    required double latitude,
    required double longitude,
    String? clinicName,
    String? mapsUrl,
  }) async {
    final webUrl = mapsUrl != null && mapsUrl.isNotEmpty
        ? Uri.parse(mapsUrl)
        : Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
          );
    final navUri = Uri.parse('google.navigation:q=$latitude,$longitude');

    try {
      if (await canLaunchUrl(navUri)) {
        return await launchUrl(navUri, mode: LaunchMode.externalApplication);
      }
      return await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    } catch (_) {
      try {
        return await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      } catch (_) {
        return false;
      }
    }
  }

  static Future<bool> launchDialer(String contactNumber) async {
    final cleaned = contactNumber.replaceAll(RegExp(r'[\s\-()]'), '');
    if (cleaned.isEmpty) return false;
    final telUri = Uri(scheme: 'tel', path: cleaned);
    try {
      return await launchUrl(telUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
