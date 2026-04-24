import 'package:flutter/material.dart';

import '../services/api_services.dart';
import '../services/backend_formatters.dart';

class IntakeLogsPage extends StatefulWidget {
  const IntakeLogsPage({super.key});

  @override
  State<IntakeLogsPage> createState() => _IntakeLogsPageState();
}

class _IntakeLogsPageState extends State<IntakeLogsPage> {
  final ApiService api = ApiService();

  List logs = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadLogs();
  }

  Future<void> loadLogs() async {
    try {
      final response = await api.getIntakeLogs();
      if (!mounted) return;
      setState(() {
        logs = response;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load intake logs: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text('Intake Logs'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF0F172A),
      ),
      body: RefreshIndicator(
        onRefresh: loadLogs,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : logs.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 120),
                      Center(child: Text('No intake logs yet.')),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: logs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      return _logCard(log);
                    },
                  ),
      ),
    );
  }

  Widget _logCard(dynamic log) {
    final scheduledDate = formatDate(log['scheduledDate']);
    final scheduledTime = formatTime(log['scheduledTime']);
    final statusColorValue = intakeStatusColor(log['status']);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: statusColorValue.withOpacity(0.12),
            child: Icon(Icons.history, color: statusColorValue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log['medicationName'] ?? 'Medication',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'Scheduled on $scheduledDate at $scheduledTime',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 6),
                Text(
                  log['notes']?.toString().isNotEmpty == true ? log['notes'].toString() : 'No notes',
                  style: const TextStyle(height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: statusColorValue.withOpacity(0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              intakeStatusLabel(log['status']),
              style: TextStyle(
                color: statusColorValue,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
