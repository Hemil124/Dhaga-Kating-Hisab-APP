import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/worker_model.dart';
import 'workers_screen.dart';
import 'entries_screen.dart';
import 'report_screen.dart';
import 'package:provider/provider.dart';
import '../theme/theme_provider.dart';
import '../theme/language_provider.dart';
import '../l10n/generated/app_localizations.dart';
import 'give_work_screen.dart';
import 'work_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Worker> allWorkers = [];
  List<Worker> filteredWorkers = [];

  int totalWorkers = 0;
  double totalAmount = 0;

  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final data = await DBHelper.instance.getWorkers();
    final amount = await DBHelper.instance.getCurrentMonthTotal();

    allWorkers = data.map((e) => Worker.fromMap(e)).toList();
    allWorkers.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    setState(() {
      filteredWorkers = allWorkers;
      totalWorkers = allWorkers.length;
      totalAmount = amount;
    });
  }

  void searchWorker(String query) {
    final q = query.toLowerCase();
    final results = allWorkers.where((w) {
      final nameMatch = w.name.toLowerCase().contains(q);
      final phoneMatch = (w.phone ?? '').toLowerCase().contains(q);
      return nameMatch || phoneMatch;
    }).toList();

    setState(() {
      filteredWorkers = results;
    });
  }

  Future<void> deleteWorker(int id) async {
    await DBHelper.instance.deleteWorker(id);
    loadData();
  }

  void addWorker() {
    TextEditingController nameController = TextEditingController();
    TextEditingController phoneController = TextEditingController();
    TextEditingController addressController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Add Worker"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(hintText: "Name"),
            ),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(hintText: "Phone"),
            ),
            TextField(
              controller: addressController,
              decoration: const InputDecoration(hintText: "Address"),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await DBHelper.instance.insertWorker({
                'name': nameController.text,
                'phone': phoneController.text,
                'address': addressController.text,
              });

              Navigator.pop(context);
              loadData();
            },
            child: const Text("Save"),
          )
        ],
      ),
    );
  }

  void openMenu(String value) {
    if (value == "report") {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ReportScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.dashboard),
        actions: [
          // PopupMenuButton(
          //   onSelected: openMenu,
          //   itemBuilder: (context) => [
          //     const PopupMenuItem(
          //       value: "report",
          //       child: Text("Monthly Report"),
          //     ),
          //   ],
          // )
          // PopupMenuButton(
          //   onSelected: (value) {
          //     if (value == "report") {
          //       Navigator.push(
          //         context,
          //         MaterialPageRoute(
          //           builder: (_) => const ReportScreen(),
          //         ),
          //       );
          //     } else if (value == "theme") {
          //       Provider.of<ThemeProvider>(context, listen: false)
          //           .toggleTheme();
          //     }
          //   },
          //   itemBuilder: (context) => [
          //
          //     const PopupMenuItem(
          //       value: "report",
          //       child: Text("Monthly Report"),
          //     ),
          //     const PopupMenuItem(
          //       value: "theme",
          //       child: Text("Dark Mode 🌙"),
          //     ),
          //   ],
          // ),
          PopupMenuButton(
            onSelected: (value) {
              if (value == "report") {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ReportScreen(),
                  ),
                );
              } else if (value == "theme") {
                Provider.of<ThemeProvider>(context, listen: false)
                    .toggleTheme();
              } else if (value == "language") {
                Provider.of<LanguageProvider>(context, listen: false)
                    .toggleLanguage();
              }
            },
            itemBuilder: (context) {
              final isDark =
                  Provider.of<ThemeProvider>(context, listen: false).isDark;
              final loc = AppLocalizations.of(context)!;

              return [
                PopupMenuItem(
                  value: "report",
                  child: Text(loc.report),
                ),
                PopupMenuItem(
                  value: "theme",
                  child: Text(
                    isDark ? "Light Mode ☀️" : "Dark Mode 🌙",
                  ),
                ),
                PopupMenuItem(
                  value: "language",
                  child: Text(loc.switchLanguage),
                ),
              ];
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Card(
                    color: Colors.blue,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            "$totalWorkers",
                            style: const TextStyle(
                              fontSize: 28,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            AppLocalizations.of(context)!.workers,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Card(
                    color: Colors.green,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(
                            "₹ $totalAmount",
                            style: const TextStyle(
                              fontSize: 20,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            AppLocalizations.of(context)!.amount,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: searchController,
              decoration: const InputDecoration(
                hintText: "Search worker by name or phone...",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: searchWorker,
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filteredWorkers.isEmpty
                  ? Center(child: Text(AppLocalizations.of(context)!.noWorkers))
                  : ListView.builder(
                      itemCount: filteredWorkers.length,
                      itemBuilder: (context, index) {
                        final worker = filteredWorkers[index];
                        final details = [worker.phone, worker.address]
                            .where(
                              (value) =>
                                  value != null && value!.trim().isNotEmpty,
                            )
                            .map((value) => value!.trim())
                            .join(" | ");

                        return ListTile(
                          title: Text(worker.name),
                          subtitle: details.isEmpty ? null : Text(details),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WorkScreen(worker: worker),
                              ),
                            ).then((_) => loadData());
                          },
                          trailing: SizedBox(
                            width: 72,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(8),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => WorkersScreen(worker: worker),
                                  ),
                                ).then((_) => loadData());
                              },
                              child: const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Icon(Icons.edit, color: Colors.blue),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const WorkersScreen(),
            ),
          ).then((_) => loadData());
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
