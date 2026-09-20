import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class OpenFdaDatasource {
  final Dio _dio;

  OpenFdaDatasource({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 10),
              headers: {'Accept': 'application/json'},
            ),
          );

  static const String _baseUrl = 'https://api.fda.gov/drug/label.json';

  static String sanitizeMedicationName(String raw) {
    var cleaned = raw.trim();
    final noisePatterns = [
      RegExp(
        r'\b(cream|ointments?|gels?|lotions?|foams?|solutions?|topical|sprays?|patch(es)?|capsules?|tablets?|pills?|syrups?|drops?)\b',
        caseSensitive: false,
      ),
      RegExp(r'\d+(\.\d+)?\s*(mg|mcg|g|ml|%)', caseSensitive: false),
      RegExp(r'\b\d+\b'),
    ];
    for (final pattern in noisePatterns) {
      cleaned = cleaned.replaceAll(pattern, ' ');
    }
    cleaned = cleaned
        .replaceAll(RegExp(r'[^\w\s-]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.isNotEmpty ? cleaned : raw.trim();
  }

  Future<String?> fetchDrugSafetyInfo(String medicationName) async {
    final cleanName = medicationName.trim();
    if (cleanName.isEmpty) return null;

    final sanitized = sanitizeMedicationName(cleanName);
    final searchQueries = <String>{
      'openfda.brand_name:"$sanitized"',
      'openfda.generic_name:"$sanitized"',
      'openfda.substance_name:"$sanitized"',
      sanitized,
      if (sanitized.toLowerCase() != cleanName.toLowerCase()) ...[
        'openfda.brand_name:"$cleanName"',
        'openfda.generic_name:"$cleanName"',
        cleanName,
      ],
    };

    for (final query in searchQueries) {
      try {
        final response = await _dio.get(
          _baseUrl,
          queryParameters: {'search': query, 'limit': 1},
        );

        if (response.statusCode == 200 && response.data != null) {
          final results = response.data['results'] as List<dynamic>?;
          if (results != null && results.isNotEmpty) {
            final first = results.first as Map<String, dynamic>;
            return _formatFdaLabel(first, cleanName);
          }
        }
      } on DioException catch (e) {
        if (e.response?.statusCode != 404) {
          debugPrint('[OpenFDA] Search notice for "$query": ${e.message}');
        }
      } catch (e) {
        debugPrint('[OpenFDA] Unexpected lookup error for "$query": $e');
      }
    }

    return "No specific FDA boxed warnings or severe contraindications found for '$cleanName'.";
  }

  String _formatFdaLabel(Map<String, dynamic> record, String medName) {
    final buffer = StringBuffer();
    buffer.writeln('FDA Registered Label for "$medName":');

    final boxed = record['boxed_warning'] as List<dynamic>?;
    if (boxed != null && boxed.isNotEmpty) {
      buffer.writeln('⚠️ [BOXED WARNING]: ${boxed.first}');
    }

    final contraindications = record['contraindications'] as List<dynamic>?;
    if (contraindications != null && contraindications.isNotEmpty) {
      buffer.writeln('🛑 [CONTRAINDICATIONS]: ${contraindications.first}');
    }

    final warnings = record['warnings'] as List<dynamic>?;
    if (warnings != null && warnings.isNotEmpty) {
      buffer.writeln('ℹ️ [WARNINGS]: ${warnings.first}');
    }

    final text = buffer.toString();
    if (text.length > 1000) {
      return '${text.substring(0, 1000)}... [truncated]';
    }
    return text.isNotEmpty
        ? text
        : 'Verified FDA label: No black box warnings.';
  }
}
