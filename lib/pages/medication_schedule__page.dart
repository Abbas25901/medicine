import 'package:flutter/material.dart';

import '../services/api_services.dart';
import '../services/backend_formatters.dart';

class MedicationSchedulePage extends StatefulWidget {
  const MedicationSchedulePage({super.key});

  @override
  State<MedicationSchedulePage> createState() => _MedicationSchedulePageState();
}

class _MedicationSchedulePageState extends State<MedicationSchedulePage> {
  final ApiService api = ApiService();
  final _formKey = GlobalKey<FormState>();

  final timesPerDayController = TextEditingController(text: '1');

  List medications = [];
  List schedules = [];
  List<String> selectedTimes = [];
  bool isLoading = true;
  bool isSaving = false;
  bool canChooseUser = false;
  bool canCreateSchedule = false;
  bool optionsLoading = true;
  List users = [];

  String? selectedMedicationId;
  String? selectedUserId;
  int selectedType = 1;
  final List<bool> selectedDays = List<bool>.filled(7, true);

  @override
  void initState() {
    super.initState();
    loadAccessData();
  }

  @override
  void dispose() {
    timesPerDayController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    try {
      final results = await Future.wait<dynamic>([
        api.getMedications(userId: selectedUserId),
        api.getSchedules(),
      ]);

      if (!mounted) return;

      final meds = results[0] as List;
      final medIds = meds.map((med) => med['id']?.toString()).toSet();

      setState(() {
        medications = meds;
        schedules = (results[1] as List)
            .where((schedule) => medIds.contains(schedule['medicationId']?.toString()))
            .toList();
        selectedMedicationId ??= medications.isNotEmpty ? medications.first['id']?.toString() : null;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading schedule: $e')),
      );
    }
  }

  Future<void> loadAccessData() async {
    try {
      final canCreate = await api.canCreateMedicationData();
      final currentUserId = await api.getCurrentUserId();
      final loadedUsers = canCreate ? await api.getUsers() : <dynamic>[];

      if (!mounted) return;

      setState(() {
        canChooseUser = canCreate;
        canCreateSchedule = canCreate;
        users = loadedUsers;
        selectedUserId = canCreate
            ? (loadedUsers.isNotEmpty ? loadedUsers.first['id']?.toString() : null)
            : currentUserId;
        optionsLoading = false;
        isLoading = true;
      });

      await loadData();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        optionsLoading = false;
        isLoading = false;
      });
    }
  }

  int _daysMask() {
    var mask = 0;
    for (var i = 0; i < selectedDays.length; i++) {
      if (selectedDays[i]) {
        mask |= (1 << i);
      }
    }
    return mask;
  }

  String _formatPickedTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute:00';
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked == null) {
      return;
    }

    final value = _formatPickedTime(picked);
    if (selectedTimes.contains(value)) {
      return;
    }

    setState(() {
      selectedTimes.add(value);
      selectedTimes.sort();
      timesPerDayController.text = selectedTimes.length.toString();
    });
  }

  Future<void> saveSchedule() async {
    if (!canCreateSchedule) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Patients cannot create schedules'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (canChooseUser && selectedUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a user first')),
      );
      return;
    }
    if (selectedMedicationId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a medication first')),
      );
      return;
    }

    setState(() => isSaving = true);
    try {
      if (selectedTimes.isEmpty) {
        throw Exception('Please add at least one time');
      }

      final created = await api.addSchedule({
        'medicationId': selectedMedicationId,
        'type': selectedType,
        'timesPerDay': int.tryParse(timesPerDayController.text.trim()),
        'daysOfWeekMask': _daysMask(),
      });

      final scheduleId = created['id']?.toString();

      if (scheduleId != null) {
        for (var i = 0; i < selectedTimes.length; i++) {
          await api.addScheduleTime(scheduleId, {
            'timeOfDay': selectedTimes[i],
            'sortOrder': i,
          });
        }
      }

      await loadData();
      if (!mounted) return;
      setState(() {
        isSaving = false;
        selectedTimes = [];
        timesPerDayController.text = '1';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Schedule saved successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save schedule: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final medicationMap = {
      for (final med in medications) med['id']?.toString(): med['name']?.toString() ?? 'Medication',
    };

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      floatingActionButton: canCreateSchedule
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              onPressed: isSaving ? null : saveSchedule,
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save schedule'),
            )
          : null,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadData,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _header(),
                ),
              ),
              if (isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                    child: canCreateSchedule ? _formCard() : _accessDeniedCard(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                    child: Text(
                      'Saved schedules',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                if (schedules.isEmpty)
                  const SliverFillRemaining(
                    child: Center(child: Text('No schedules yet')),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final schedule = schedules[index];
                          final medicationName = medicationMap[schedule['medicationId']?.toString()] ?? 'Medication';
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _scheduleCard(schedule, medicationName),
                          );
                        },
                        childCount: schedules.length,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF312E81), Color(0xFF0F766E)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.schedule_outlined, color: Colors.white, size: 30),
          SizedBox(height: 14),
          Text(
            'Medication schedules',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Create the backend schedule record first, then add its reminder times.',
            style: TextStyle(color: Colors.white70, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _formCard() {
    return Form(
      key: _formKey,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Create schedule',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (optionsLoading)
              const LinearProgressIndicator()
            else if (canChooseUser) ...[
              if (users.isNotEmpty)
                DropdownButtonFormField<String>(
                  value: selectedUserId,
                  decoration: const InputDecoration(
                    labelText: 'User',
                    border: OutlineInputBorder(),
                  ),
                  items: users
                      .map(
                        (user) => DropdownMenuItem<String>(
                          value: user['id']?.toString(),
                          child: Text(
                            '${user['fullName'] ?? 'User'}${user['email'] != null ? ' | ${user['email']}' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) async {
                    setState(() {
                      selectedUserId = value;
                      selectedMedicationId = null;
                      selectedTimes = [];
                      timesPerDayController.text = '1';
                      isLoading = true;
                    });
                    await loadData();
                  },
                  validator: (value) => value == null ? 'Select a user' : null,
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'No users available to assign schedules to.',
                    style: TextStyle(color: Color(0xFF9A3412)),
                  ),
                ),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<String>(
              value: selectedMedicationId,
              decoration: const InputDecoration(
                labelText: 'Medication',
                border: OutlineInputBorder(),
              ),
              items: medications
                  .map(
                    (med) => DropdownMenuItem<String>(
                      value: med['id']?.toString(),
                      child: Text(med['name']?.toString() ?? 'Medication'),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() => selectedMedicationId = value);
              },
              validator: (value) => value == null ? 'Select a medication' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: selectedType,
              decoration: const InputDecoration(
                labelText: 'Schedule type',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 1, child: Text('Every Day')),
                DropdownMenuItem(value: 2, child: Text('Times Per Day')),
                DropdownMenuItem(value: 3, child: Text('Custom Days')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedType = value);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: timesPerDayController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Times per day',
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
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.access_time),
                label: const Text('Choose time'),
              ),
            ),
            const SizedBox(height: 12),
            if (selectedTimes.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final time in selectedTimes)
                    InputChip(
                      label: Text(time.substring(0, 5)),
                      onDeleted: () {
                        setState(() {
                          selectedTimes.remove(time);
                          timesPerDayController.text = selectedTimes.length.toString();
                        });
                      },
                    ),
                ],
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Text(
                  'No times selected yet',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            const SizedBox(height: 16),
            const Text(
              'Days of week',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < selectedDays.length; i++)
                  FilterChip(
                    label: Text(const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'][i]),
                    selected: selectedDays[i],
                    onSelected: (value) {
                      setState(() => selectedDays[i] = value);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDFA),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'Tip: tap Choose time to add one or more reminder times. The app will create the schedule and attach each selected time.',
                style: TextStyle(color: Color(0xFF115E59), height: 1.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accessDeniedCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Schedule creation is not available for patients.',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF9A3412),
            ),
          ),
          SizedBox(height: 8),
          Text(
            'You can review existing schedules, but only Doctor and Admin users can create new schedule records and reminder times.',
            style: TextStyle(color: Color(0xFF9A3412), height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _scheduleCard(dynamic schedule, String medicationName) {
    final times = (schedule['times'] as List?) ?? [];
    final days = daysFromMask((schedule['daysOfWeekMask'] ?? 0) as int);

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
              const CircleAvatar(
                backgroundColor: Color(0xFF0F766E),
                child: Icon(Icons.medication_outlined, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicationName,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${scheduleTypeLabel(schedule['type'])} | ${schedule['timesPerDay'] ?? '-'} times/day',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _chip('Days: ${days.isEmpty ? 'Every day' : days.join(', ')}'),
              _chip('Times: ${times.length}'),
            ],
          ),
          const SizedBox(height: 12),
          if (times.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final time in times)
                  _timeChip(formatTime(time['timeOfDay'])),
              ],
            ),
        ],
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F766E).withOpacity(0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF0F766E),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _timeChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}
