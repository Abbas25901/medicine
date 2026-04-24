import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_services.dart';
import '../services/backend_formatters.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final ApiService api = ApiService();

  Map<String, dynamic> user = {};
  List medications = [];
  List schedules = [];
  List logs = [];
  Map<String, dynamic>? notificationSettings;
  bool canCreate = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    try {
      final results = await Future.wait<dynamic>([
        api.getUserProfile(),
        api.getMedications(),
        api.getSchedules(),
        api.getIntakeLogs(),
        api.getNotificationSettings(),
        api.canCreateMedicationData(),
      ]);

      if (!mounted) return;

      final meds = results[1] as List;
      final userMedicationIds = meds.map((med) => med['id']?.toString()).toSet();

      setState(() {
        user = (results[0] as Map).cast<String, dynamic>();
        medications = meds;
        schedules = (results[2] as List)
            .where((schedule) => userMedicationIds.contains(schedule['medicationId']?.toString()))
            .toList();
        logs = results[3] as List;
        notificationSettings = results[4] as Map<String, dynamic>?;
        canCreate = results[5] as bool;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load dashboard: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadData,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _header()),
              if (isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                SliverToBoxAdapter(child: _statsRow()),
                SliverToBoxAdapter(child: _quickActions(context)),
                SliverToBoxAdapter(child: _sectionHeader('Upcoming medications', 'Based on your medication list')),
                SliverToBoxAdapter(child: _medicationPreview()),
                SliverToBoxAdapter(child: _sectionHeader('Latest intake logs', 'What happened most recently')),
                SliverToBoxAdapter(child: _intakeLogList()),
                SliverToBoxAdapter(child: _sectionHeader('Notification settings', 'Reminder preferences from the backend')),
                SliverToBoxAdapter(child: _notificationCard()),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final fullName = (user['fullName'] ?? 'User').toString();
    final email = (user['email'] ?? '').toString();
    final activeCount = medications.where((med) => medicationStatusLabel(med['status']) == 'Active').length;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF0F766E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white.withOpacity(0.14),
                child: Text(
                  initialsFromName(fullName),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => context.go('/profile'),
                icon: const Icon(Icons.person_outline, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Welcome back, $fullName',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            email.isEmpty ? 'Your medication dashboard is ready.' : email,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _headerMetric('${medications.length}', 'medications'),
              const SizedBox(width: 10),
              _headerMetric('$activeCount', 'active'),
              const SizedBox(width: 10),
              _headerMetric('${schedules.length}', 'schedules'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerMetric(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.12),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white70)),
          ],
        ),
      ),
    );
  }

  Widget _statsRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(child: _infoCard('Refill reminders', notificationSettings?['refillAlertsEnabled'] == true ? 'Enabled' : 'Disabled', Icons.notifications_active_outlined)),
          const SizedBox(width: 12),
          Expanded(child: _infoCard('Dose reminders', notificationSettings?['doseRemindersEnabled'] == true ? 'Enabled' : 'Disabled', Icons.alarm_outlined)),
        ],
      ),
    );
  }

  Widget _infoCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0F766E).withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: const Color(0xFF0F766E), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActions(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          _actionChip(Icons.medication_outlined, 'My meds', () => context.go('/medications')),
          _actionChip(Icons.history_outlined, 'Intake logs', () => context.go('/intake-logs')),
          if (canCreate) _actionChip(Icons.add, 'Add medication', () => context.go('/add')),
          if (canCreate) _actionChip(Icons.schedule_outlined, 'Schedule', () => context.go('/schedule')),
          _actionChip(Icons.person_outline, 'Profile', () => context.go('/profile')),
        ],
      ),
    );
  }

  Widget _actionChip(IconData icon, String label, VoidCallback onTap) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: const Color(0xFF0F766E)),
      label: Text(label),
      labelStyle: const TextStyle(color: Color(0xFF0F172A)),
      backgroundColor: Colors.white,
      side: BorderSide(color: const Color(0xFF0F766E).withOpacity(0.12)),
      onPressed: onTap,
    );
  }

  Widget _sectionHeader(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _medicationPreview() {
    final list = medications.take(3).toList();
    if (list.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text('No medications yet.'),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: list.map((med) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _medCard(med),
        )).toList(),
      ),
    );
  }

  Widget _medCard(dynamic med) {
    final schedule = med['schedule'] as Map<String, dynamic>?;
    final scheduleText = schedule == null
        ? 'No schedule linked'
        : '${scheduleTypeLabel(schedule['type'])} | ${(schedule['times'] as List?)?.length ?? 0} times';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xFF0F766E).withOpacity(0.12),
                child: const Icon(Icons.medication_outlined, color: Color(0xFF0F766E)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      med['name'] ?? '',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${medicationFormLabel(med['form'])} | ${medicationStatusLabel(med['status'])}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(med['notes'] ?? 'No notes yet', style: const TextStyle(height: 1.4)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _miniPill('Dose', '${med['unitsPerDose'] ?? 1} ${med['unitsLabel'] ?? 'pill'}')),
              const SizedBox(width: 10),
              Expanded(child: _miniPill('Supply', med['currentSupplyUnits']?.toString() ?? '--')),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDFA),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              scheduleText,
              style: const TextStyle(
                color: Color(0xFF115E59),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniPill(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _intakeLogList() {
    final list = logs.take(4).toList();
    if (list.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text('No intake logs yet.'),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: list.map((log) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: intakeStatusColor(log['status']).withOpacity(0.12),
                  child: Icon(Icons.history, color: intakeStatusColor(log['status'])),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        log['medicationName'] ?? 'Medication',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatDate(log['scheduledDate'])} | ${formatTime(log['scheduledTime'])}',
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: intakeStatusColor(log['status']).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    intakeStatusLabel(log['status']),
                    style: TextStyle(
                      color: intakeStatusColor(log['status']),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _notificationCard() {
    final leadMinutes = notificationSettings?['reminderLeadMinutes']?.toString() ?? '10';
    final quietFrom = formatTime(notificationSettings?['quietFrom']);
    final quietTo = formatTime(notificationSettings?['quietTo']);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active_outlined, color: Color(0xFF0F766E)),
                const SizedBox(width: 10),
                Text(
                  notificationSettings == null ? 'Not configured yet' : 'Configured',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Lead minutes: $leadMinutes'),
            Text('Quiet hours: $quietFrom - $quietTo'),
          ],
        ),
      ),
    );
  }
}
