import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api_services.dart';
import '../services/backend_formatters.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  final ApiService api = ApiService();
  final TextEditingController searchController = TextEditingController();

  List medications = [];
  List filteredMedications = [];
  bool canCreateMedication = false;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    searchController.addListener(_applyFilter);
    fetchMedications();
  }

  @override
  void dispose() {
    searchController.removeListener(_applyFilter);
    searchController.dispose();
    super.dispose();
  }

  void _applyFilter() {
    final query = searchController.text.trim().toLowerCase();
    setState(() {
      filteredMedications = medications.where((med) {
        final name = (med['name'] ?? '').toString().toLowerCase();
        final notes = (med['notes'] ?? '').toString().toLowerCase();
        return query.isEmpty || name.contains(query) || notes.contains(query);
      }).toList();
    });
  }

  Future<void> fetchMedications() async {
    try {
      final results = await Future.wait<dynamic>([
        api.getMedications(),
        api.canCreateMedicationData(),
      ]);

      if (!mounted) return;
      setState(() {
        medications = results[0] as List;
        filteredMedications = results[0] as List;
        canCreateMedication = results[1] as bool;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading medications: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      floatingActionButton: canCreateMedication
          ? FloatingActionButton.extended(
              backgroundColor: const Color(0xFF0F766E),
              foregroundColor: Colors.white,
              onPressed: () => context.go('/add'),
              icon: const Icon(Icons.add),
              label: const Text('Add medication'),
            )
          : null,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: fetchMedications,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _header(),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: TextField(
                    controller: searchController,
                    decoration: InputDecoration(
                      hintText: 'Search medications or notes',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: _statCard(
                          'Total',
                          medications.length.toString(),
                          Icons.medication,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _statCard(
                          'Active',
                          medications
                              .where((m) => medicationStatusLabel(m['status']) == 'Active')
                              .length
                              .toString(),
                          Icons.check_circle_outline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 14)),
              if (isLoading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filteredMedications.isEmpty)
                const SliverFillRemaining(
                  child: Center(
                    child: Text(
                      'No medications found',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final med = filteredMedications[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _medCard(med),
                        );
                      },
                      childCount: filteredMedications.length,
                    ),
                  ),
                ),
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
          colors: [Color(0xFF0F172A), Color(0xFF0F766E)],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.inventory_2_outlined, color: Colors.white, size: 30),
          const SizedBox(height: 14),
          const Text(
            'Your medications',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            canCreateMedication
                ? 'Forms, strengths, refill tracking, and notes are all mapped to the backend model.'
                : 'You can view your medications and their linked schedules only.',
            style: const TextStyle(color: Colors.white70, height: 1.4),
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
              Text(
                value,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _medCard(dynamic med) {
    final schedule = med['schedule'] as Map<String, dynamic>?;
    final scheduleTimes = (schedule?['times'] as List?) ?? [];
    final scheduleLabel = schedule == null
        ? 'No schedule yet'
        : '${scheduleTypeLabel(schedule['type'])} • ${scheduleTimes.length} times';
    final strength = [
      med['strengthValue'],
      med['strengthUnit'],
    ].where((e) => e != null && e.toString().isNotEmpty).join(' ');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.medication_outlined, color: Color(0xFF0F766E)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      med['name'] ?? '',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      [
                        medicationFormLabel(med['form']),
                        if (strength.isNotEmpty) strength,
                      ].join(' • '),
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              _chip(medicationStatusLabel(med['status'])),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            med['notes'] ?? 'No notes available',
            style: const TextStyle(height: 1.4),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _miniMetric(
                  'Dose',
                  '${med['unitsPerDose'] ?? 1} ${med['unitsLabel'] ?? 'pill'}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _miniMetric(
                  'Supply',
                  med['currentSupplyUnits']?.toString() ?? '--',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              scheduleLabel,
              style: const TextStyle(
                color: Color(0xFF166534),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (scheduleTimes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in scheduleTimes)
                  _timePill((item['timeOfDay'] ?? '').toString()),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _timePill(String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF0F766E).withOpacity(0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        formatTime(value),
        style: const TextStyle(
          color: Color(0xFF0F766E),
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: statusColor(text).withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: statusColor(text),
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _miniMetric(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
