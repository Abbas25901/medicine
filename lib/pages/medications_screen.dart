import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});

  @override
  State<MedicationScreen> createState() =>
      _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {

  int selectedTab = 3;

  List medications = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchMedications();
  }

  /// 🔥 API CALL
  Future fetchMedications() async {
    try {
      final response = await Dio().get(
        "http://hassanhadi-001-site1.ltempurl.com/api/Medication",
      );

      setState(() {
        medications = response.data;
        isLoading = false;
      });

    } catch (e) {
      print(e);
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F6F8),

      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xff0F5C5E),
        onPressed: () {},
        child: const Icon(Icons.add),
      ),

      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              const SizedBox(height: 20),

              const Text(
                "Medication Log",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 20),

              /// 🔥 LOADING OR DATA
              Expanded(
                child: isLoading
                    ? const Center(
                    child: CircularProgressIndicator())
                    : medications.isEmpty
                    ? const Center(
                    child: Text("No medications"))
                    : ListView.builder(
                  itemCount: medications.length,
                  itemBuilder: (context, index) {
                    final med = medications[index];

                    return Padding(
                      padding:
                      const EdgeInsets.only(bottom: 15),
                      child: medicationCard(
                        title: med["name"] ?? "No name",
                        subtitle:
                        med["description"] ?? "",
                        progress:
                        (med["progress"] ?? 0).toDouble(),
                        daysLeft:
                        (med["daysLeft"] ?? 0).toString(),
                        pillsLeft:
                        (med["pillsLeft"] ?? 0).toString(),
                        date: med["endDate"] ?? "",
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// CARD
  Widget medicationCard({
    required String title,
    required String subtitle,
    required double progress,
    required String daysLeft,
    required String pillsLeft,
    required String date,
  }) {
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
              Expanded(
                child: Column(
                  crossAxisAlignment:
                  CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold)),
                    Text(subtitle),
                  ],
                ),
              ),
              const Icon(Icons.medication,
                  color: Color(0xff0F5C5E)),
            ],
          ),

          const SizedBox(height: 10),

          Text("End: $date"),
          Text("Progress: ${(progress * 100).toInt()}%"),

          const SizedBox(height: 10),

          LinearProgressIndicator(
            value: progress,
            color: const Color(0xff0F5C5E),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(child: Text("Days: $daysLeft")),
              Expanded(child: Text("Pills: $pillsLeft")),
            ],
          )
        ],
      ),
    );
  }
}