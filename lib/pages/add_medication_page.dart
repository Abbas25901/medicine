import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../services/api_services.dart';

class AddTreatmentScreen extends StatefulWidget {
  const AddTreatmentScreen({super.key});

  @override
  State<AddTreatmentScreen> createState() => _AddTreatmentScreenState();
}

class _AddTreatmentScreenState extends State<AddTreatmentScreen> {

  final ApiService api = ApiService();
  final TextEditingController nameController = TextEditingController();

  String selectedType = "Pills";
  int dose = 1;

  bool isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text(
          "Add Treatment",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const Text("Medication Name"),
            const SizedBox(height: 8),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  hintText: "e.g. Panadol",
                  border: InputBorder.none,
                ),
              ),
            ),

            const SizedBox(height: 20),

            const Text("Treatment Type"),
            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _typeItem("Pills", Icons.medication),
                _typeItem("Injection", Icons.vaccines),
                _typeItem("Syrup", Icons.local_drink),
              ],
            ),

            const SizedBox(height: 20),

            const Text("Dose"),
            const SizedBox(height: 10),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("$dose", style: const TextStyle(fontSize: 20)),
                Row(
                  children: [
                    IconButton(
                      onPressed: () {
                        if (dose > 1) setState(() => dose--);
                      },
                      icon: const Icon(Icons.remove),
                    ),
                    IconButton(
                      onPressed: () {
                        setState(() => dose++);
                      },
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: isLoading ? null : saveMedication,
                child: isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("Save"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _typeItem(String text, IconData icon) {
    final isSelected = selectedType == text;

    return GestureDetector(
      onTap: () => setState(() => selectedType = text),
      child: Container(
        width: 100,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: isSelected ? Colors.blue.shade100 : Colors.grey.shade200,
        ),
        child: Column(
          children: [
            Icon(icon),
            const SizedBox(height: 6),
            Text(text),
          ],
        ),
      ),
    );
  }


  Future<void> saveMedication() async {

    String name = nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter name")),
      );
      return;
    }

    setState(() => isLoading = true);

    final requestData = {
      "name": name,
      "form": selectedType == "Pills"
          ? 1
          : selectedType == "Injection"
          ? 2
          : 3,
      "unitsPerDose": dose,
    };

    print("======== SENDING DATA ========");
    print(requestData);

    try {

      final result = await api.addMedication(requestData);

      print("======== SUCCESS ========");
      print(result);

      setState(() => isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Saved ✅"),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);

    } catch (e) {

      setState(() => isLoading = false);

      if (e is DioException) {
        print("======== ERROR ========");
        print(e.response?.data);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Failed ❌"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}