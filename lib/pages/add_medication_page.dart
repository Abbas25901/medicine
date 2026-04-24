import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_services.dart';
import '../services/backend_formatters.dart';

class AddTreatmentScreen extends StatefulWidget {
  const AddTreatmentScreen({super.key});

  @override
  State<AddTreatmentScreen> createState() => _AddTreatmentScreenState();
}

class _AddTreatmentScreenState extends State<AddTreatmentScreen> {
  final ApiService api = ApiService();
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final strengthValueController = TextEditingController();
  final strengthUnitController = TextEditingController();
  final unitsPerDoseController = TextEditingController(text: '1');
  final unitsLabelController = TextEditingController(text: 'pill');
  final notesController = TextEditingController();
  final refillThresholdController = TextEditingController();
  final currentSupplyController = TextEditingController();

  final _formOptions = const [
    (1, 'Tablet'),
    (2, 'Injection'),
    (3, 'Liquid'),
    (4, 'Capsule'),
    (5, 'Drops'),
    (99, 'Other'),
  ];

  final _statusOptions = const [
    (1, 'Active'),
    (2, 'As Needed'),
    (3, 'Archived'),
  ];

  int selectedForm = 1;
  int selectedStatus = 1;
  bool refillReminderEnabled = false;
  bool isLoading = false;
  bool canChooseUser = false;
  bool canCreateMedication = false;
  bool optionsLoading = true;
  String? selectedUserId;
  List users = [];

  @override
  void initState() {
    super.initState();
    loadAccessData();
  }

  Future<void> loadAccessData() async {
    try {
      final canCreate = await api.canCreateMedicationData();
      final currentUserId = await api.getCurrentUserId();
      List loadedUsers = [];

      if (canCreate) {
        loadedUsers = await api.getUsers();
      }

      if (!mounted) return;
      setState(() {
        canChooseUser = canCreate;
        canCreateMedication = canCreate;
        users = loadedUsers;
        selectedUserId = canCreate
            ? (loadedUsers.isNotEmpty ? loadedUsers.first['id']?.toString() : null)
            : currentUserId;
        optionsLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        optionsLoading = false;
      });
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    strengthValueController.dispose();
    strengthUnitController.dispose();
    unitsPerDoseController.dispose();
    unitsLabelController.dispose();
    notesController.dispose();
    refillThresholdController.dispose();
    currentSupplyController.dispose();
    super.dispose();
  }

  Future<void> saveMedication() async {
    if (!canCreateMedication) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Patients cannot create medications'),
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

    setState(() => isLoading = true);

    try {
      final payload = <String, dynamic>{
        'name': nameController.text.trim(),
        'form': selectedForm,
        'strengthValue': strengthValueController.text.trim().isEmpty
            ? null
            : strengthValueController.text.trim(),
        'strengthUnit': strengthUnitController.text.trim().isEmpty
            ? null
            : strengthUnitController.text.trim(),
        'unitsPerDose': double.tryParse(unitsPerDoseController.text.trim()) ?? 1,
        'unitsLabel': unitsLabelController.text.trim().isEmpty
            ? 'pill'
            : unitsLabelController.text.trim(),
        'status': selectedStatus,
        'notes': notesController.text.trim().isEmpty
            ? null
            : notesController.text.trim(),
        'refillReminderEnabled': refillReminderEnabled,
        'refillThresholdUnits': refillThresholdController.text.trim().isEmpty
            ? null
            : int.tryParse(refillThresholdController.text.trim()),
        'currentSupplyUnits': currentSupplyController.text.trim().isEmpty
            ? null
            : double.tryParse(currentSupplyController.text.trim()),
      };

      if (selectedUserId != null) {
        payload['userId'] = selectedUserId;
      }

      await api.addMedication(payload);

      if (!mounted) return;
      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medication saved successfully'),
          backgroundColor: Colors.green,
        ),
      );

      context.go('/medications');
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save medication: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        title: const Text('Add Medication'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF0F172A),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _headerCard(),
              const SizedBox(height: 16),
              if (optionsLoading)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: LinearProgressIndicator(),
                )
              else if (!canCreateMedication)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Medication creation is not available for patients.',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF9A3412),
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'You can view your medications from the list, but creating new medication records is limited to Doctor and Admin users.',
                        style: TextStyle(color: Color(0xFF9A3412), height: 1.4),
                      ),
                    ],
                  ),
                )
              else if (canChooseUser)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Assign to user'),
                    const SizedBox(height: 12),
                    if (users.isNotEmpty)
                      _fieldCard(
                        child: DropdownButtonFormField<String>(
                          value: selectedUserId,
                          decoration: const InputDecoration(
                            labelText: 'User',
                            border: InputBorder.none,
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
                          onChanged: (value) {
                            setState(() => selectedUserId = value);
                          },
                          validator: (value) {
                            if (canChooseUser && (value == null || value.isEmpty)) {
                              return 'Select a user';
                            }
                            return null;
                          },
                        ),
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
                          'No users available to assign this medication.',
                          style: TextStyle(color: Color(0xFF9A3412)),
                        ),
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              _sectionTitle('Medication details'),
              const SizedBox(height: 12),
              _fieldCard(
                child: TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Medication name',
                    hintText: 'e.g. Panadol',
                    border: InputBorder.none,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Medication name is required';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _fieldCard(
                      child: DropdownButtonFormField<int>(
                        value: selectedForm,
                        decoration: const InputDecoration(
                          labelText: 'Form',
                          border: InputBorder.none,
                        ),
                        items: _formOptions
                            .map(
                              (item) => DropdownMenuItem(
                                value: item.$1,
                                child: Text(item.$2),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => selectedForm = value);
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _fieldCard(
                      child: DropdownButtonFormField<int>(
                        value: selectedStatus,
                        decoration: const InputDecoration(
                          labelText: 'Status',
                          border: InputBorder.none,
                        ),
                        items: _statusOptions
                            .map(
                              (item) => DropdownMenuItem(
                                value: item.$1,
                                child: Text(item.$2),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => selectedStatus = value);
                          }
                        },
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _fieldCard(
                      child: TextFormField(
                        controller: strengthValueController,
                        decoration: const InputDecoration(
                          labelText: 'Strength value',
                          hintText: '500',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _fieldCard(
                      child: TextFormField(
                        controller: strengthUnitController,
                        decoration: const InputDecoration(
                          labelText: 'Strength unit',
                          hintText: 'mg',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _fieldCard(
                      child: TextFormField(
                        controller: unitsPerDoseController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Units per dose',
                          hintText: '1',
                          border: InputBorder.none,
                        ),
                        validator: (value) {
                          if (double.tryParse(value ?? '') == null) {
                            return 'Enter a valid number';
                          }
                          return null;
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _fieldCard(
                      child: TextFormField(
                        controller: unitsLabelController,
                        decoration: const InputDecoration(
                          labelText: 'Units label',
                          hintText: 'pill',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _fieldCard(
                child: TextFormField(
                  controller: notesController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Instructions, warnings, or special notes',
                    border: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _sectionTitle('Refill tracking'),
              const SizedBox(height: 12),
              SwitchListTile(
                value: refillReminderEnabled,
                onChanged: (value) {
                  setState(() => refillReminderEnabled = value);
                },
                contentPadding: EdgeInsets.zero,
                title: const Text('Enable refill reminders'),
                subtitle: const Text('Track remaining supply and refill threshold'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _fieldCard(
                      child: TextFormField(
                        controller: refillThresholdController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Refill threshold',
                          hintText: '10',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _fieldCard(
                      child: TextFormField(
                        controller: currentSupplyController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Current supply',
                          hintText: '30',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (canCreateMedication)
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : saveMedication,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Save medication',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.medication_outlined, color: Colors.white, size: 30),
          SizedBox(height: 14),
          Text(
            'Create a medication',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Match the fields used by the backend so every medication saves correctly.',
            style: TextStyle(color: Colors.white70, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _fieldCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF0F172A),
      ),
    );
  }
}
