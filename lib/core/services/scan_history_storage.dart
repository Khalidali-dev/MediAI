import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/scan_record_model.dart';

class ScanHistoryStorage {
  static const String _storageKey = 'mediscan_scan_history_v1';

  static Future<void> saveScan(ScanRecord record) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingJsonList = prefs.getStringList(_storageKey) ?? [];

      final updatedList = existingJsonList.where((item) {
        try {
          final map = json.decode(item) as Map<String, dynamic>;
          return map['id'] != record.id;
        } catch (_) {
          return true;
        }
      }).toList();

      updatedList.insert(0, record.toJson());

      await prefs.setStringList(_storageKey, updatedList);
      debugPrint(
        '[ScanHistory] Saved record: ${record.id} (${record.lesionName})',
      );
    } catch (e) {
      debugPrint('[ScanHistory] Error saving record: $e');
    }
  }

  static Future<List<ScanRecord>> getAllScans() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = prefs.getStringList(_storageKey) ?? [];

      final records = <ScanRecord>[];
      for (final raw in jsonList) {
        try {
          records.add(ScanRecord.fromJson(raw));
        } catch (e) {
          debugPrint('[ScanHistory] Deserialization error for entry: $e');
        }
      }

      records.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      return records;
    } catch (e) {
      debugPrint('[ScanHistory] Error fetching records: $e');
      return [];
    }
  }

  static Future<void> deleteScan(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingJsonList = prefs.getStringList(_storageKey) ?? [];

      final updatedList = existingJsonList.where((item) {
        try {
          final map = json.decode(item) as Map<String, dynamic>;
          return map['id'] != id;
        } catch (_) {
          return true;
        }
      }).toList();

      await prefs.setStringList(_storageKey, updatedList);
      debugPrint('[ScanHistory] Deleted record: $id');
    } catch (e) {
      debugPrint('[ScanHistory] Error deleting record: $e');
    }
  }

  static Future<void> clearAllScans() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
      debugPrint('[ScanHistory] Cleared all local scan records.');
    } catch (e) {
      debugPrint('[ScanHistory] Error clearing records: $e');
    }
  }
}
