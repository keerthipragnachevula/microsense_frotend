import 'package:flutter/material.dart';
import '../models/risk_result.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';

class VerdictScreen extends StatefulWidget {
  final ScanResponse scan;
  final String? barcode;

  const VerdictScreen({super.key, required this.scan, this.barcode});

  @override
  State<VerdictScreen> createState() => _VerdictScreenState();
}

class _VerdictScreenState extends State<VerdictScreen> {
  bool _savedToHistory = false;

  @override
  void initState() {
    super.initState();
    _saveToHistory();
  }

  Future<void> _saveToHistory() async {
    await HistoryService.addEntry(
      productName: widget.scan.productName ?? 'Scanned ingredients',
      verdict: widget.scan.risk.verdict,
      summary: widget.scan.risk.summary,
    );
    if (mounted) setState(() => _savedToHistory = true);
  }

  Color _verdictColor(RiskLevel level) {
    switch (level) {
      case RiskLevel.high:
        return const Color(0xFFD32F2F);
      case RiskLevel.medium:
        return const Color(0xFFF9A825);
      case RiskLevel.low:
        return const Color(0xFF2E7D32);
      case RiskLevel.unknown:
        return Colors.grey;
    }
  }

  String _verdictLabel(RiskLevel level) {
    switch (level) {
      case RiskLevel.high:
        return 'High Risk';
      case RiskLevel.medium:
        return 'Medium Risk';
      case RiskLevel.low:
        return 'Low Risk';
      case RiskLevel.unknown:
        return 'Unknown';
    }
  }

  IconData _verdictIcon(RiskLevel level) {
    switch (level) {
      case RiskLevel.high:
        return Icons.warning_amber_rounded;
      case RiskLevel.medium:
        return Icons.info_outline;
      case RiskLevel.low:
        return Icons.check_circle_outline;
      case RiskLevel.unknown:
        return Icons.help_outline;
    }
  }

  Future<void> _showReportDialog() async {
    if (widget.barcode == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reporting is only available for barcode scans right now.'),
        ),
      );
      return;
    }
    final controller = TextEditingController();
    final message = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report an issue'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'e.g. Ingredient list looks outdated / wrong product matched',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Submit'),
          ),
        ],
      ),
    );

    if (message == null || message.isEmpty) return;

    try {
      final ok = await ApiService()
          .submitReport(barcode: widget.barcode!, message: message);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ok ? 'Thanks — report submitted.' : 'Could not submit report.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not submit report. Try again later.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final risk = widget.scan.risk;
    final color = _verdictColor(risk.verdict);

    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (widget.scan.productName != null) ...[
            Text(widget.scan.productName!,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            if (widget.barcode != null)
              Text('Barcode: ${widget.barcode}',
                  style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 16),
          ],
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withOpacity(0.4)),
            ),
            child: Column(
              children: [
                Icon(_verdictIcon(risk.verdict), color: color, size: 40),
                const SizedBox(height: 8),
                Text(
                  _verdictLabel(risk.verdict),
                  style: TextStyle(
                    color: color,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text('Risk score: ${risk.score}',
                    style: TextStyle(color: color.withOpacity(0.9))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (risk.summary.isNotEmpty)
            Text(risk.summary, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 20),
          Text('Flagged ingredients (${risk.flaggedIngredients.length})',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (risk.flaggedIngredients.isEmpty)
            const Text('Nothing flagged in our database — looks clean.')
          else
            ...risk.flaggedIngredients.map(
              (ing) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(ing.name,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          Chip(
                            label: Text(ing.category, style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(ing.explanation,
                          style: TextStyle(color: Colors.grey[700], fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: _showReportDialog,
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Report an issue with this result'),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
