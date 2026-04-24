import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_services.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {

  final ApiService api = ApiService();

  Map user = {};
  List history = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future loadData() async {
    try {
      final userData = await api.getUserProfile();
      final meds = await api.getMedications();

      setState(() {
        user = userData;
        history = meds.take(2).toList();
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
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_none),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Notifications clicked")),
                    );
                  },
                ),
                const Text(
                  "MedTrack",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                    fontSize: 18,
                  ),
                ),
                const CircleAvatar(),
              ],
            ),

            const SizedBox(height: 20),


            Center(
              child: Stack(
                children: [
                  const CircleAvatar(
                    radius: 45,
                    backgroundColor: Colors.grey,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: () {
                        print("Edit image");
                      },
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Colors.teal,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(6),
                        child: const Icon(Icons.edit, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),


            Center(
              child: Text(
                user['name'] ?? "User Name",
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold),
              ),
            ),

            const SizedBox(height: 5),

            Center(
              child: Text(
                "Age: ${user['age'] ?? '--'}",
                style: const TextStyle(color: Colors.grey),
              ),
            ),

            const SizedBox(height: 15),


            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: () {
                  context.go('/dashboard');
                },
                child: const Text("Edit Profile"),
              ),
            ),

            const SizedBox(height: 20),


            const Text(
              "Health Metrics",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(child: metricCard("WEIGHT", "84.5 kg")),
                const SizedBox(width: 10),
                Expanded(child: metricCard("HEART RATE", "72 bpm")),
              ],
            ),

            const SizedBox(height: 10),

            metricCard("BLOOD PRESSURE", "120/80"),
            const SizedBox(height: 10),
            metricCard("HEIGHT", "182 cm"),

            const SizedBox(height: 20),


            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Medication History",
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {
                    context.go('/medications');
                  },
                  child: const Text("View All"),
                )
              ],
            ),

            const SizedBox(height: 10),

            ...history.map((med) {
              return listTile(med['name'] ?? '');
            }),

            const SizedBox(height: 20),


            const Text(
              "Settings",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            settingItem("Notifications", () {
              print("Notifications");
            }),

            settingItem("Privacy & Security", () {
              print("Privacy");
            }),

            settingItem("Help Support", () {
              print("Help");
            }),

            const SizedBox(height: 10),


            ListTile(
              title: const Text(
                "Log Out",
                style: TextStyle(color: Colors.red),
              ),
              trailing: const Icon(Icons.logout, color: Colors.red),
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove("token");

                context.go('/login');
              },
            ),
          ],
        ),
      ),
    );
  }


  Widget metricCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 5),
          Text(value,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }


  Widget listTile(String name) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        title: Text(name),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          print("Open $name");
        },
      ),
    );
  }


  Widget settingItem(String title, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        title: Text(title),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: onTap,
      ),
    );
  }
}