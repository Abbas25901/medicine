import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/api_services.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {

  final ApiService api = ApiService();

  String userName = "Loading...";
  List medicines = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future loadData() async {
    try {
      final meds = await api.getMedications();
      final user = await api.getUserProfile();

      setState(() {
        medicines = meds;
        userName = user['name'] ?? "User";
        isLoading = false;
      });

    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F6F7),

      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
          padding: const EdgeInsets.all(16),
          children: [

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                CircleAvatar(radius: 22),
                Text(
                  "Wellness Tracker",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
                Icon(Icons.notifications_none),
              ],
            ),

            const SizedBox(height: 20),

            Text(
              "Good Morning, $userName",
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold),
            ),

            Text(
              "You have ${medicines.length} medications today",
              style: const TextStyle(color: Colors.grey),
            ),

            const SizedBox(height: 20),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [

                buildCard(Icons.calendar_today, "Schedule", () {
                  context.go('/schedule');
                }),

                buildCard(Icons.add, "Add Med", () {
                  context.go('/add');
                }),

                buildCard(Icons.medication, "My Meds", () {
                  context.go('/medications');
                }),

                buildCard(Icons.person, "Profile", () {
                  context.go('/profile');
                }),
              ],
            ),

            const SizedBox(height: 20),

            const Text(
              "Upcoming Doses",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            ...medicines.take(3).map((med) {
              return buildMedCard(med);
            }),

            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.teal.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lightbulb_outline, color: Colors.teal),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Stay hydrated between doses today.",
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildCard(IconData icon, String title, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.teal, size: 28),
            const SizedBox(height: 10),
            Text(title),
          ],
        ),
      ),
    );
  }

  Widget buildMedCard(dynamic med) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const CircleAvatar(child: Icon(Icons.medication)),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(med['name'] ?? ''),
                  Text("${med['time'] ?? ''}"),
                ],
              ),
            ],
          ),
          ElevatedButton(
            onPressed: () {},
            child: const Text("Log"),
          )
        ],
      ),
    );
  }
}