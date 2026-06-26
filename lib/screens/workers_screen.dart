import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/worker_model.dart';
import 'entries_screen.dart';
import '../l10n/generated/app_localizations.dart';

class WorkersScreen extends StatefulWidget {
  final Worker? worker;

  const WorkersScreen({super.key, this.worker});

  @override
  State<WorkersScreen> createState() => _WorkersScreenState();
}

class _WorkersScreenState extends State<WorkersScreen> {
  List<Worker> workers = [];
  List<Worker> allWorkers = [];
  List<Worker> filteredWorkers = [];
  TextEditingController searchController = TextEditingController();

  Worker? selectedWorker;

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadWorkers();

    if (widget.worker != null) {
      setWorkerForEdit(widget.worker!);
    }
  }

  Future<void> loadWorkers() async {
    final data = await DBHelper.instance.getWorkers();

    allWorkers = data.map((e) => Worker.fromMap(e)).toList();

    setState(() {
      filteredWorkers = allWorkers;
    });
  }

  void setWorkerForEdit(Worker w) {
    selectedWorker = w;
    nameController.text = w.name;
    phoneController.text = w.phone ?? "";
    addressController.text = w.address ?? "";
  }

  Future<void> saveWorker() async {

    if (nameController.text.isEmpty ||
        phoneController.text.isEmpty ||
        addressController.text.isEmpty) {

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.allFieldsRequired)),
      );
      return;
    }

    if (phoneController.text.length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.phone10Digits)),
      );
      return;
    }

    if (selectedWorker == null) {
      await DBHelper.instance.insertWorker({
        'name': nameController.text,
        'phone': phoneController.text,
        'address': addressController.text,
      });
    } else {
      await DBHelper.instance.updateWorker(selectedWorker!.id!, {
        'name': nameController.text,
        'phone': phoneController.text,
        'address': addressController.text,
      });
    }

    Navigator.pop(context, true);
  }



  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.worker == null ? loc.addWorker : loc.updateWorker,
        ),
      ),
      body: Column(
        children: [

          // 🧾 FORM
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    hintText: loc.enterWorkerName,
                    labelText: loc.name,
                    prefixIcon: const Icon(Icons.person),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    hintText: loc.enterPhoneNumber,
                    labelText: loc.phone,
                    prefixIcon: const Icon(Icons.phone),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                TextField(
                  controller: addressController,
                  decoration: InputDecoration(
                    hintText: loc.enterAddress,
                    labelText: loc.address,
                    prefixIcon: const Icon(Icons.location_on),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: Colors.blue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    onPressed: saveWorker,
                    child: Text(
                      selectedWorker == null ? loc.addWorker : loc.updateWorker,
                        style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
