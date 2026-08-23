import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/risk_result.dart';

/// Simple on-device scan history, stored as a JSON list in
/// SharedPreferences. Good enough for a demo; swap for Firestore later if
/// you want history synced across devices.
class HistoryEntry {
  final String productName;
  final RiskLevel verdict;
  final String summary;
  final DateTime scannedAt;

  HistoryEntry({
    required this.productName,
    required this.verdict,
    required this.summary,
    required this.scannedAt,
  });

  Map<String, dynamic> toJson() => {
        'productName': productName,
        'verdict': verdict.name,
        'summary': summary,
        'scannedAt': scannedAt.toIso8601String(),
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        productName: json['productName'] ?? 'Unknown',
        verdict: riskLevelFromString(json['verdict']),
        summary: json['summary'] ?? '',
        scannedAt: DateTime.tryParse(json['scannedAt'] ?? '') ?? DateTime.now(),
      );
}

class HistoryService {
  static const _key = 'microsense_scan_history';
  static const _maxEntries = 50;

  static Future<void> addEntry({
    required String productName,
    required RiskLevel verdict,
    required String summary,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final entries = await getHistory();

    entries.insert(
      0,
      HistoryEntry(
        productName: productName,
        verdict: verdict,
        summary: summary,
        scannedAt: DateTime.now(),
      ),
    );

    final trimmed = entries.take(_maxEntries).toList();
    final jsonList = trimmed.map((e) => e.toJson()).toList();
    await prefs.setString(_key, jsonEncode(jsonList));
  }

  static Future<List<HistoryEntry>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final List<dynamic> decoded = jsonDecode(raw);
    return decoded
        .map((e) => HistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
