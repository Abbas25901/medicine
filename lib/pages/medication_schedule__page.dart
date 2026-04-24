import 'package:flutter/material.dart';
import '../services/api_services.dart';

class MedicineSchedulePage extends StatefulWidget {
  const MedicineSchedulePage({Key? key}) : super(key: key);

  @override
  State<MedicineSchedulePage> createState() => _MedicineSchedulePageState();
}

class _MedicineSchedulePageState extends State<MedicineSchedulePage> {

  final ApiService api = ApiService();

  List schedules = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchSchedule();
  }

  Future fetchSchedule() async {

    try {

      var response = await api.dio.get("/api/MedicationSchedule");

      setState(() {
        schedules = response.data;
        isLoading = false;
      });

    } catch (e) {

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error loading schedule"),
        ),
      );
    }
  }

  List getMorning() {
    return schedules.where((med) => med["period"] == "Morning").toList();
  }

  List getAfternoon() {
    return schedules.where((med) => med["period"] == "Afternoon").toList();
  }

  List getEvening() {
    return schedules.where((med) => med["period"] == "Evening").toList();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor: const Color(0xFFF3F5F9),

      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: const Color(0xFF3A7BFF),
        child: const Icon(Icons.add, size: 28),
      ),

      body: SafeArea(

        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),

          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                const SizedBox(height: 10),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person, color: Colors.grey),
                    ),
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.add, color: Colors.blue),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                const Text(
                  "Today",
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 5),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text(
                      "Schedule",
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      "Today",
                      style: TextStyle(
                        fontSize: 16,
                        color: Color(0xFF3A7BFF),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                if (getMorning().isNotEmpty) ...[
                  _sectionTitle("Morning"),
                  ...getMorning().map((med) => _medicineCard(
                    icon: Icons.wb_sunny,
                    title: med["medicationName"] ?? "Medicine",
                    subtitle: med["time"] ?? "",
                    isActive: true,
                    iconColor: Colors.orange,
                  ))
                ],

                const SizedBox(height: 20),

                if (getAfternoon().isNotEmpty) ...[
                  _sectionTitle("Afternoon"),
                  ...getAfternoon().map((med) => _medicineCard(
                    icon: Icons.wb_cloudy,
                    title: med["medicationName"] ?? "Medicine",
                    subtitle: med["time"] ?? "",
                    isActive: true,
                    iconColor: Colors.blue,
                  ))
                ],

                const SizedBox(height: 20),

                if (getEvening().isNotEmpty) ...[
                  _sectionTitle("Evening"),
                  ...getEvening().map((med) => _medicineCard(
                    icon: Icons.nightlight_round,
                    title: med["medicationName"] ?? "Medicine",
                    subtitle: med["time"] ?? "",
                    isActive: true,
                    iconColor: Colors.purple,
                  ))
                ],

                const SizedBox(height: 80),

              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _sectionTitle(String title) {

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  static Widget _medicineCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isActive,
    required Color iconColor,
  }) {

    return Container(

      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),

      child: Row(
        children: [

          CircleAvatar(
            radius: 24,
            backgroundColor: iconColor.withOpacity(0.15),
            child: Icon(icon, color: iconColor),
          ),

          const SizedBox(width: 15),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 13,
                  ),
                ),

              ],
            ),
          ),

          Switch(
            value: isActive,
            onChanged: (value) {},
            activeColor: const Color(0xFF3A7BFF),
          ),

        ],
      ),
    );
  }
}