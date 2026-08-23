/// Data models that mirror the shape returned by the MicroSense backend
/// (`/scan/barcode` and `/scan/ocr`). Keep these in sync with
/// `src/services/riskEngine.js` on the backend.

class FlaggedIngredient {
  final String name;
  final String category;
  final int riskWeight;
  final String explanation;

  FlaggedIngredient({
    required this.name,
    required this.category,
    required this.riskWeight,
    required this.explanation,
  });

  factory FlaggedIngredient.fromJson(Map<String, dynamic> json) {
    return FlaggedIngredient(
      name: json['name']?.toString() ?? 'Unknown',
      category: json['category']?.toString() ?? 'Uncategorized',
      riskWeight: (json['riskWeight'] is int)
          ? json['riskWeight']
          : int.tryParse(json['riskWeight']?.toString() ?? '0') ?? 0,
      explanation: json['explanation']?.toString() ?? '',
    );
  }
}

enum RiskLevel { low, medium, high, unknown }

RiskLevel riskLevelFromString(String? value) {
  switch ((value ?? '').toLowerCase()) {
    case 'high':
      return RiskLevel.high;
    case 'medium':
      return RiskLevel.medium;
    case 'low':
      return RiskLevel.low;
    default:
      return RiskLevel.unknown;
  }
}

class RiskResult {
  final RiskLevel verdict;
  final int score;
  final List<FlaggedIngredient> flaggedIngredients;
  final int ingredientCount;
  final String summary;

  RiskResult({
    required this.verdict,
    required this.score,
    required this.flaggedIngredients,
    required this.ingredientCount,
    required this.summary,
  });

  factory RiskResult.fromJson(Map<String, dynamic> json) {
    final flaggedJson = (json['flaggedIngredients'] as List<dynamic>? ?? []);
    return RiskResult(
      verdict: riskLevelFromString(json['verdict']?.toString()),
      score: (json['score'] is int)
          ? json['score']
          : int.tryParse(json['score']?.toString() ?? '0') ?? 0,
      flaggedIngredients: flaggedJson
          .map((e) => FlaggedIngredient.fromJson(e as Map<String, dynamic>))
          .toList(),
      ingredientCount: (json['ingredientCount'] is int)
          ? json['ingredientCount']
          : int.tryParse(json['ingredientCount']?.toString() ?? '0') ?? 0,
      summary: json['summary']?.toString() ?? '',
    );
  }
}

/// Top-level response wrapper for /scan/barcode and /scan/ocr.
/// Backend returns product info (when scanning by barcode) plus the risk
/// result. `productName`/`barcode` may be null for OCR-only scans.
class ScanResponse {
  final bool success;
  final String? productName;
  final String? barcode;
  final RiskResult risk;

  ScanResponse({
    required this.success,
    this.productName,
    this.barcode,
    required this.risk,
  });

  factory ScanResponse.fromJson(Map<String, dynamic> json) {
    return ScanResponse(
      success: json['success'] == true,
      productName: json['productName']?.toString(),
      barcode: json['barcode']?.toString(),
      risk: RiskResult.fromJson(
        (json['risk'] ?? json['result'] ?? {}) as Map<String, dynamic>,
      ),
    );
  }
}
