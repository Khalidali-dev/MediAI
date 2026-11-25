import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../firebase_options.dart';
import '../models/clinic_recommendation_model.dart';
import 'location_service.dart';
import 'patient_profile_service.dart';

class ClinicLocatorService {
  ClinicLocatorService._();

  static final Dio _dio = Dio(
    BaseOptions(
      headers: {
        'User-Agent':
            'MediScanAI/1.0 (healthcare-triage@mediscanai.org)',
      },
      connectTimeout: const Duration(milliseconds: 6000),
      receiveTimeout: const Duration(milliseconds: 6000),
    ),
  );

  static final Map<String, List<ClinicRecommendation>> _runtimeDynamicCache = {};
  static final Map<String, ({double lat, double lng})> _dynamicCityCoordsCache = {};

  static void clearCache() {
    _runtimeDynamicCache.clear();
    _dynamicCityCoordsCache.clear();
  }

  static Future<({double lat, double lng})?> resolveCityCoordinates(String cityName) async {
    final clean = cityName.trim().toLowerCase();
    if (clean.isEmpty) return null;

    if (_dynamicCityCoordsCache.containsKey(clean)) {
      return _dynamicCityCoordsCache[clean];
    }

    try {
      final res = await _dio.get<dynamic>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': cityName,
          'format': 'json',
          'limit': '1',
        },
      );
      final list = res.data is String ? json.decode(res.data as String) : res.data;
      if (list is List && list.isNotEmpty) {
        final item = list.first as Map<String, dynamic>;
        final lat = double.tryParse(item['lat']?.toString() ?? '');
        final lng = double.tryParse(item['lon']?.toString() ?? '');
        if (lat != null && lng != null) {
          final coords = (lat: lat, lng: lng);
          _dynamicCityCoordsCache[clean] = coords;
          return coords;
        }
      }
    } catch (_) {}

    return null;
  }

  static ({double lat, double lng}) getCoordinatesForCity(String cityName) {
    final clean = cityName.trim().toLowerCase();
    if (_dynamicCityCoordsCache.containsKey(clean)) {
      return _dynamicCityCoordsCache[clean]!;
    }
    // Asynchronously resolve in background for future queries
    resolveCityCoordinates(cityName);
    return (lat: 0.0, lng: 0.0);
  }

  static List<ClinicRecommendation> getOfflineCachedClinics(
    double lat,
    double lng, {
    double radiusMeters = 30000,
    double maxDistanceKm = 35.0,
  }) {
    final List<ClinicRecommendation> matching = [];
    for (final entry in _runtimeDynamicCache.entries) {
      for (final clinic in entry.value) {
        final d = Geolocator.distanceBetween(lat, lng, clinic.latitude, clinic.longitude);
        if (d <= radiusMeters || (d / 1000.0) <= maxDistanceKm) {
          final distKm = double.parse((d / 1000.0).toStringAsFixed(1));
          matching.add(clinic.copyWith(distanceKm: distKm));
        }
      }
    }
    final Map<String, ClinicRecommendation> unique = {};
    for (final c in matching) {
      unique['${c.name}_${c.latitude.toStringAsFixed(3)}'] = c;
    }
    final results = unique.values.toList();
    results.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));
    return results;
  }

  static Future<List<ClinicRecommendation>> getNearbyClinics(
    double lat,
    double lng, {
    double radiusMeters = 25000,
    Dio? dioClient,
    bool forceOfflineOnly = false,
  }) async {
    if (lat == 0.0 && lng == 0.0) {
      final userCity = PatientProfileService.profile.city;
      final resolved = await resolveCityCoordinates(userCity);
      if (resolved != null) {
        lat = resolved.lat;
        lng = resolved.lng;
      }
    }

    if (lat == 0.0 && lng == 0.0) {
      return [];
    }

    final cacheKey = '${lat.toStringAsFixed(2)}_${lng.toStringAsFixed(2)}_${radiusMeters.toInt()}';
    if (_runtimeDynamicCache.containsKey(cacheKey) && !forceOfflineOnly) {
      return _runtimeDynamicCache[cacheKey]!;
    }

    if (forceOfflineOnly) {
      return getOfflineCachedClinics(lat, lng, radiusMeters: radiusMeters);
    }

    final client = dioClient ?? _dio;

    final googleResults = await _fetchFromGooglePlaces(lat, lng, radiusMeters, client);
    if (googleResults.isNotEmpty) {
      _runtimeDynamicCache[cacheKey] = googleResults;
      return googleResults;
    }

    final nominatimResults = await _fetchFromNominatim(lat, lng, radiusMeters, client);
    if (nominatimResults.isNotEmpty) {
      _runtimeDynamicCache[cacheKey] = nominatimResults;
      return nominatimResults;
    }

    final overpassResults = await _fetchFromOverpass(lat, lng, radiusMeters, client);
    if (overpassResults.isNotEmpty) {
      _runtimeDynamicCache[cacheKey] = overpassResults;
      return overpassResults;
    }

    return getOfflineCachedClinics(lat, lng, radiusMeters: radiusMeters);
  }

  static Future<List<ClinicRecommendation>> _fetchFromGooglePlaces(
    double lat,
    double lng,
    double radiusMeters,
    Dio client,
  ) async {
    try {
      final apiKey = DefaultFirebaseOptions.android.apiKey;
      if (apiKey.isEmpty) return [];

      final url = 'https://places.googleapis.com/v1/places:searchNearby';
      final response = await client.post<dynamic>(
        url,
        data: {
          'includedTypes': ['hospital', 'medical_clinic', 'doctor'],
          'maxResultCount': 20,
          'locationRestriction': {
            'circle': {
              'center': {'latitude': lat, 'longitude': lng},
              'radius': radiusMeters,
            },
          },
        },
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'X-Goog-Api-Key': apiKey,
            'X-Goog-FieldMask':
                'places.id,places.displayName,places.formattedAddress,places.location,places.rating,places.internationalPhoneNumber,places.googleMapsUri,places.primaryTypeDisplayName',
          },
          sendTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );

      if (response.statusCode != 200 || response.data == null) return [];

      Map<String, dynamic> data;
      if (response.data is Map<String, dynamic>) {
        data = response.data as Map<String, dynamic>;
      } else if (response.data is String) {
        data = json.decode(response.data as String) as Map<String, dynamic>;
      } else {
        return [];
      }

      final places = data['places'] as List<dynamic>?;
      if (places == null || places.isEmpty) return [];

      final List<ClinicRecommendation> results = [];
      for (final p in places) {
        if (p is! Map<String, dynamic>) continue;
        final name = (p['displayName'] as Map<String, dynamic>?)?['text']?.toString() ?? 'Medical Clinic';
        final addr = p['formattedAddress']?.toString() ?? '';
        final location = p['location'] as Map<String, dynamic>?;
        final placeLat = (location?['latitude'] as num?)?.toDouble() ?? lat;
        final placeLng = (location?['longitude'] as num?)?.toDouble() ?? lng;
        final rating = (p['rating'] as num?)?.toDouble() ?? 4.7;
        final phone = p['internationalPhoneNumber']?.toString() ?? '';
        final mapsUrl = p['googleMapsUri']?.toString() ??
            'https://www.google.com/maps/search/?api=1&query=$placeLat,$placeLng';
        final typeDisplay = (p['primaryTypeDisplayName'] as Map<String, dynamic>?)?['text']?.toString() ??
            'Hospital & Dermatology Center';

        final distMeters = Geolocator.distanceBetween(lat, lng, placeLat, placeLng);
        final distKm = double.parse((distMeters / 1000.0).toStringAsFixed(1));

        results.add(
          ClinicRecommendation(
            id: p['id']?.toString() ?? 'gplace_${results.length}',
            name: name,
            specialty: typeDisplay,
            address: addr,
            city: _extractCityFromAddress(addr),
            rating: rating,
            contactNumber: phone,
            latitude: placeLat,
            longitude: placeLng,
            mapsUrl: mapsUrl,
            distanceKm: distKm,
          ),
        );
      }

      results.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));
      return results;
    } catch (_) {
      return [];
    }
  }

  static Future<List<ClinicRecommendation>> _fetchFromNominatim(
    double lat,
    double lng,
    double radiusMeters,
    Dio client,
  ) async {
    try {
      final deltaLat = (radiusMeters / 111320.0);
      final deltaLng = (radiusMeters / (111320.0 * math.cos(lat * math.pi / 180.0))).abs();
      final minLat = (lat - deltaLat).toStringAsFixed(5);
      final maxLat = (lat + deltaLat).toStringAsFixed(5);
      final minLng = (lng - deltaLng).toStringAsFixed(5);
      final maxLng = (lng + deltaLng).toStringAsFixed(5);
      final viewbox = '$minLng,$maxLat,$maxLng,$minLat';

      final queries = ['hospital', 'clinic'];
      final List<dynamic> allRaw = [];

      await Future.wait(
        queries.map((q) async {
          try {
            final res = await client.get<dynamic>(
              'https://nominatim.openstreetmap.org/search',
              queryParameters: {
                'format': 'json',
                'q': q,
                'viewbox': viewbox,
                'bounded': '1',
                'limit': '25',
              },
              options: Options(
                sendTimeout: const Duration(seconds: 4),
                receiveTimeout: const Duration(seconds: 4),
              ),
            );
            if (res.data is List) {
              allRaw.addAll(res.data as List<dynamic>);
            } else if (res.data is String) {
              final parsed = json.decode(res.data as String);
              if (parsed is List) allRaw.addAll(parsed);
            }
          } catch (_) {}
        }),
      );

      if (allRaw.isEmpty) return [];

      final List<ClinicRecommendation> results = [];
      final Set<String> seen = {};

      for (final item in allRaw) {
        if (item is! Map<String, dynamic>) continue;
        final rawLat = item['lat'] != null ? double.tryParse(item['lat'].toString()) : null;
        final rawLng = item['lon'] != null ? double.tryParse(item['lon'].toString()) : null;
        if (rawLat == null || rawLng == null) continue;

        final rawName = item['name']?.toString().trim();
        final displayName = item['display_name']?.toString().trim() ?? '';
        final name = (rawName != null && rawName.isNotEmpty)
            ? rawName
            : displayName.split(',').first.trim();

        if (name.isEmpty) continue;

        final dedupe = '${name.toLowerCase()}_${rawLat.toStringAsFixed(3)}_${rawLng.toStringAsFixed(3)}';
        if (seen.contains(dedupe)) continue;
        seen.add(dedupe);

        final distMeters = Geolocator.distanceBetween(lat, lng, rawLat, rawLng);
        if (distMeters > radiusMeters * 1.3) continue;

        final distKm = double.parse((distMeters / 1000.0).toStringAsFixed(1));
        final type = item['type']?.toString().toLowerCase() ?? '';
        final specialty = type == 'hospital'
            ? 'General Hospital & Emergency Care'
            : (type.contains('clinic')
                ? 'Clinical Outpatient & Dermatology'
                : 'Medical Facility');

        results.add(
          ClinicRecommendation(
            id: 'osm_${item['place_id'] ?? results.length}',
            name: name,
            specialty: specialty,
            address: displayName,
            city: _extractCityFromAddress(displayName),
            rating: 4.6,
            contactNumber: '',
            latitude: rawLat,
            longitude: rawLng,
            mapsUrl: 'https://www.google.com/maps/search/?api=1&query=$rawLat,$rawLng',
            distanceKm: distKm,
          ),
        );
      }

      results.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));
      return results;
    } catch (_) {
      return [];
    }
  }

  static Future<List<ClinicRecommendation>> _fetchFromOverpass(
    double lat,
    double lng,
    double radiusMeters,
    Dio client,
  ) async {
    final radius = radiusMeters.toInt();
    final query = '''
[out:json][timeout:5];
(
  node["amenity"~"hospital|clinic|doctors"](around:$radius,$lat,$lng);
  way["amenity"~"hospital|clinic|doctors"](around:$radius,$lat,$lng);
);
out center tags;
''';

    final endpoints = [
      'https://overpass.kumi.systems/api/interpreter',
      'https://overpass-api.de/api/interpreter',
    ];

    for (final endpoint in endpoints) {
      try {
        final res = await client.post<dynamic>(
          endpoint,
          data: 'data=${Uri.encodeQueryComponent(query)}',
          options: Options(
            contentType: Headers.formUrlEncodedContentType,
            responseType: ResponseType.json,
            sendTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 4),
          ),
        );
        final data = res.data is String ? json.decode(res.data as String) : res.data;
        if (data is Map<String, dynamic>) {
          final elements = data['elements'] as List<dynamic>?;
          if (elements != null && elements.isNotEmpty) {
            final List<ClinicRecommendation> results = [];
            final Set<String> seen = {};

            for (final el in elements) {
              if (el is! Map<String, dynamic>) continue;
              final tags = el['tags'] as Map<String, dynamic>? ?? {};
              double? elLat = (el['lat'] as num?)?.toDouble();
              double? elLng = (el['lon'] as num?)?.toDouble();
              if (elLat == null && el['center'] is Map) {
                elLat = (el['center']['lat'] as num?)?.toDouble();
                elLng = (el['center']['lon'] as num?)?.toDouble();
              }
              if (elLat == null || elLng == null) continue;

              final name = tags['name']?.toString() ?? tags['name:en']?.toString() ?? tags['amenity']?.toString();
              if (name == null || name.isEmpty) continue;

              final dedupe = '${name.toLowerCase()}_${elLat.toStringAsFixed(3)}';
              if (seen.contains(dedupe)) continue;
              seen.add(dedupe);

              final distMeters = Geolocator.distanceBetween(lat, lng, elLat, elLng);
              final distKm = double.parse((distMeters / 1000.0).toStringAsFixed(1));

              results.add(
                ClinicRecommendation(
                  id: 'overpass_${el['id']}',
                  name: name,
                  specialty: tags['amenity'] == 'hospital' ? 'Hospital & Emergency' : 'Medical Clinic',
                  address: tags['addr:street']?.toString() ?? tags['addr:city']?.toString() ?? 'Nearby Healthcare Facility',
                  city: tags['addr:city']?.toString() ?? '',
                  rating: 4.6,
                  contactNumber: tags['phone']?.toString() ?? '',
                  latitude: elLat,
                  longitude: elLng,
                  mapsUrl: 'https://www.google.com/maps/search/?api=1&query=$elLat,$elLng',
                  distanceKm: distKm,
                ),
              );
            }

            if (results.isNotEmpty) {
              results.sort((a, b) => (a.distanceKm ?? 0).compareTo(b.distanceKm ?? 0));
              return results;
            }
          }
        }
      } catch (_) {}
    }
    return [];
  }

  static String _extractCityFromAddress(String address) {
    if (address.isEmpty) return '';
    final parts = address.split(',').map((p) => p.trim()).toList();
    if (parts.length >= 2) {
      return parts[parts.length - 2];
    }
    return parts.first;
  }

  static Future<List<ClinicRecommendation>> getNearbyClinicsForDevice({
    double radiusMeters = 25000,
    Dio? dioClient,
  }) async {
    final pos = await LocationService.instance.getCurrentCoordinates();
    if (pos == null) {
      final userCity = PatientProfileService.profile.city;
      final cityCoords = await resolveCityCoordinates(userCity);
      if (cityCoords != null) {
        return getNearbyClinics(
          cityCoords.lat,
          cityCoords.lng,
          radiusMeters: radiusMeters,
          dioClient: dioClient,
        );
      }
      return [];
    }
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
