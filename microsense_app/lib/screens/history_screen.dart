import 'package:flutter/material.dart';
import '../models/risk_result.dart';
import '../services/history_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<HistoryEntry>> _future;

  @override
  void initState() {
    super.initState();
    _future = HistoryService.getHistory();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear history',
            onPressed: () async {
              await HistoryService.clear();
              setState(() => _future = HistoryService.getHistory());
            },
          ),
        ],
      ),
      body: FutureBuilder<List<HistoryEntry>>(
        future: _future,
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snapshot.data!;
          if (entries.isEmpty) {
            return const Center(child: Text('No scans yet.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final e = entries[i];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _verdictColor(e.verdict).withOpacity(0.15),
                    child: Icon(Icons.circle, size: 12, color: _verdictColor(e.verdict)),
                  ),
                  title: Text(e.productName),
                  subtitle: Text(e.summary, maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: Text(
                    '${e.scannedAt.hour.toString().padLeft(2, '0')}:${e.scannedAt.minute.toString().padLeft(2, '0')}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
