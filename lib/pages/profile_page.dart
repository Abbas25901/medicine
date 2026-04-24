import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_services.dart';
import '../services/backend_formatters.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final ApiService api = ApiService();

  final _settingsFormKey = GlobalKey<FormState>();
  final reminderLeadController = TextEditingController(text: '10');
  final quietFromController = TextEditingController();
  final quietToController = TextEditingController();

  Map<String, dynamic> user = {};
  List medications = [];
  List logs = [];
  Map<String, dynamic>? settings;
  bool isLoading = true;
  bool isSavingSettings = false;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    reminderLeadController.dispose();
    quietFromController.dispose();
    quietToController.dispose();
    super.dispose();
  }

  TimeOfDay _parseTimeOfDay(String value) {
    final parts = value.split(':');
    if (parts.length < 2) {
      return TimeOfDay.now();
    }

    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }

  Future<void> _pickQuietTime(TextEditingController controller) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: controller.text.trim().isEmpty
          ? TimeOfDay.now()
          : _parseTimeOfDay(controller.text.trim()),
    );

    if (picked == null) {
      return;
    }

    setState(() {
      controller.text = _formatTimeOfDay(picked);
    });
  }

  Future<void> loadData() async {
    try {
      final results = await Future.wait<dynamic>([
        api.getUserProfile(),
        api.getMedications(),
        api.getIntakeLogs(),
        api.getNotificationSettings(),
      ]);

      if (!mounted) return;

      settings = results[3] as Map<String, dynamic>?;
      reminderLeadController.text = settings?['reminderLeadMinutes']?.toString() ?? '10';
      quietFromController.text = settings?['quietFrom']?.toString() ?? '';
      quietToController.text = settings?['quietTo']?.toString() ?? '';

      setState(() {
        user = (results[0] as Map).cast<String, dynamic>();
        medications = results[1] as List;
        logs = results[2] as List;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load profile: $e')),
      );
    }
  }

  Future<void> saveSettings() async {
    if (!_settingsFormKey.currentState!.validate()) {
      return;
    }

    setState(() => isSavingSettings = true);
    try {
      final payload = <String, dynamic>{
        'doseRemindersEnabled': settings?['doseRemindersEnabled'] ?? true,
        'refillAlertsEnabled': settings?['refillAlertsEnabled'] ?? true,
        'reminderLeadMinutes': int.tryParse(reminderLeadController.text.trim()) ?? 10,
        'quietFrom': quietFromController.text.trim().isEmpty ? null : quietFromController.text.trim(),
        'quietTo': quietToController.text.trim().isEmpty ? null : quietToController.text.trim(),
      };

      settings = await api.saveNotificationSettings(payload);
      if (!mounted) return;
      setState(() => isSavingSettings = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Notification settings saved'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isSavingSettings = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save settings: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullName = (user['fullName'] ?? 'User').toString();
    final email = (user['email'] ?? '').toString();
    final role = userRoleLabel(user['role']);
    final quietFrom = formatTime(settings?['quietFrom']);
    final quietTo = formatTime(settings?['quietTo']);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadData,
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    _header(fullName, email, role),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _statCard('Meds', medications.length.toString(), Icons.medication_outlined)),
                        const SizedBox(width: 12),
                        Expanded(child: _statCard('Logs', logs.length.toString(), Icons.history_outlined)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    _sectionTitle('Account'),
                    const SizedBox(height: 10),
                    _infoTile(Icons.person_outline, 'Full name', fullName),
                    _infoTile(Icons.email_outlined, 'Email', email.isEmpty ? '--' : email),
                    _infoTile(Icons.badge_outlined, 'Role', role.isEmpty ? '--' : role),
                    const SizedBox(height: 18),
                    _sectionTitle('Notification settings'),
                    const SizedBox(height: 10),
                    _infoTile(
                      Icons.schedule_outlined,
                      'Quiet hours',
                      '$quietFrom - $quietTo',
                    ),
                    _infoTile(
                      Icons.alarm_outlined,
                      'Reminder lead',
                      '${settings?['reminderLeadMinutes'] ?? 10} minutes before',
                    ),
                    Form(
                      key: _settingsFormKey,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            _switchRow(
                              title: 'Dose reminders',
                              value: settings?['doseRemindersEnabled'] ?? true,
                              onChanged: (value) {
                                setState(() {
                                  settings ??= {};
                                  settings!['doseRemindersEnabled'] = value;
                                });
                              },
                            ),
                            _switchRow(
                              title: 'Refill alerts',
                              value: settings?['refillAlertsEnabled'] ?? true,
                              onChanged: (value) {
                                setState(() {
                                  settings ??= {};
                                  settings!['refillAlertsEnabled'] = value;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: reminderLeadController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Reminder lead minutes',
                                border: OutlineInputBorder(),
                              ),
                              validator: (value) {
                                if (int.tryParse(value ?? '') == null) {
                                  return 'Enter a valid number';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: quietFromController,
                              readOnly: true,
                              onTap: () => _pickQuietTime(quietFromController),
                              decoration: InputDecoration(
                                labelText: 'Quiet from',
                                hintText: 'Pick a time',
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.schedule_outlined),
                                  onPressed: () => _pickQuietTime(quietFromController),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: quietToController,
                              readOnly: true,
                              onTap: () => _pickQuietTime(quietToController),
                              decoration: InputDecoration(
                                labelText: 'Quiet to',
                                hintText: 'Pick a time',
                                border: const OutlineInputBorder(),
                                suffixIcon: IconButton(
                                  icon: const Icon(Icons.schedule_outlined),
                                  onPressed: () => _pickQuietTime(quietToController),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: ElevatedButton(
                                onPressed: isSavingSettings ? null : saveSettings,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F766E),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                                child: isSavingSettings
                                    ? const CircularProgressIndicator(color: Colors.white)
                                    : const Text('Save settings'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _sectionTitle('Recent intake logs'),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => context.go('/intake-logs'),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('View all intake logs'),
                        ),
                      ),
                    ),
                    if (logs.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: Text('No intake logs yet.'),
                      )
                    else
                      ...logs.take(4).map(_logCard),
                    const SizedBox(height: 18),
                    _sectionTitle('Session'),
                    const SizedBox(height: 10),
                    ListTile(
                      tileColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      leading: const Icon(Icons.logout, color: Colors.red),
                      title: const Text('Log out'),
                      onTap: () async {
                        await api.logout();
                        if (!mounted) return;
                        context.go('/login');
                      },
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _header(String fullName, String email, String role) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF111827), Color(0xFF0F766E)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white.withOpacity(0.14),
                child: Text(
                  initialsFromName(fullName),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => context.go('/dashboard'),
                icon: const Icon(Icons.home_outlined, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            fullName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            email.isEmpty ? 'No email available' : email,
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              role.isEmpty ? 'User' : role,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF0F766E).withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: const Color(0xFF0F766E)),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.grey)),
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
    );
  }

  Widget _infoTile(IconData icon, String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        tileColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Icon(icon, color: const Color(0xFF0F766E)),
        title: Text(title),
        subtitle: Text(value),
      ),
    );
  }

  Widget _switchRow({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      value: value,
      activeColor: const Color(0xFF0F766E),
      onChanged: onChanged,
    );
  }

  Widget _logCard(dynamic log) {
    final scheduledDate = formatDate(log['scheduledDate']);
    final scheduledTime = formatTime(log['scheduledTime']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
                  'Scheduled on $scheduledDate at $scheduledTime',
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
  }
}
