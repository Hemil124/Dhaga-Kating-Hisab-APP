import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/entry_model.dart';
import '../models/worker_model.dart';
import 'entries_screen.dart';
import 'dart:io';
import 'package:excel/excel.dart' as ex;
import 'package:open_filex/open_filex.dart';
import '../l10n/generated/app_localizations.dart';


class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  List<Worker> workers = [];
  Worker? selectedWorker;

  List<Entry> entries = [];

  String selectedMonth =
  DateTime.now().month.toString().padLeft(2, '0');
  String selectedYear = DateTime.now().year.toString();

  // ✅ FIXED MONTH LIST
  final List<Map<String, String>> months = [
    {"num": "01", "name": "1 January"},
    {"num": "02", "name": "2 February"},
    {"num": "03", "name": "3 March"},
    {"num": "04", "name": "4 April"},
    {"num": "05", "name": "5 May"},
    {"num": "06", "name": "6 June"},
    {"num": "07", "name": "7 July"},
    {"num": "08", "name": "8 August"},
    {"num": "09", "name": "9 September"},
    {"num": "10", "name": "10 October"},
    {"num": "11", "name": "11 November"},
    {"num": "12", "name": "12 December"},
  ];

  // ✅ LAST 5 YEARS ONLY
  List<String> getYears() {
    int currentYear = DateTime.now().year;
    return List.generate(5, (i) => (currentYear - i).toString());
  }

  @override
  void initState() {
    super.initState();
    loadWorkers();
  }

  Future<void> loadWorkers() async {
    final data = await DBHelper.instance.getWorkers();

    List<Worker> temp =
    data.map((e) => Worker.fromMap(e)).toList();

    // ✅ SORT A → Z
    temp.sort((a, b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    setState(() {
      workers = temp;

      // optional: auto select first after sorting
      if (workers.isNotEmpty) {
        selectedWorker = workers.first;
      }
    });
  }

  Future<void> filterData() async {
    if (selectedWorker == null) return;

    final data = await DBHelper.instance.getFilteredEntries(
        selectedWorker!.id!, selectedMonth, selectedYear);

    setState(() {
      entries = data.map((e) => Entry.fromMap(e)).toList();
    });
  }

  double getTotalAmount() {
    return entries.fold(0, (sum, e) => sum + e.amount);
  }

  int getTotalPieces() {
    return entries.fold(0, (sum, e) => sum + e.pieces);
  }

  Future<void> exportExcel() async {
    if (entries.isEmpty) return;

    var excel = ex.Excel.createExcel();
    String sheetName = excel.getDefaultSheet()!;
    ex.Sheet sheet = excel[sheetName];

    // 📌 HEADER SECTION
    sheet.appendRow(["Monthly Report"]);
    sheet.appendRow(["Worker: ${selectedWorker?.name ?? ""}"]);
    sheet.appendRow(["Month: $selectedMonth   Year: $selectedYear"]);

    // ⬇️ EMPTY ROW
    sheet.appendRow([""]);

    // 📊 TABLE HEADER
    sheet.appendRow(["Date", "Pieces", "Rate", "Amount", "Note"]);

    // 📋 DATA
    for (var e in entries) {
      sheet.appendRow([
        e.date,
        e.pieces,
        e.rate,
        e.amount,
        e.note ?? ""
      ]);
    }

    // ⬇️ EMPTY ROW
    sheet.appendRow([]);

    // 💰 TOTAL
    sheet.appendRow([
      "TOTAL",
      getTotalPieces(),
      "",
      getTotalAmount(),
      ""
    ]);

    try {
      Directory dir = Directory('/storage/emulated/0/Download');

      // 🔥 FILE NAME FIX
      String workerName = selectedWorker?.name ?? "report";
      String fileName =
          "${workerName}_${selectedMonth}${selectedYear}.xlsx";

      final file = File("${dir.path}/$fileName");

      final bytes = excel.encode();
      if (bytes == null) throw Exception("Excel empty");

      await file.writeAsBytes(bytes);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Saved: $fileName")),
      );
      OpenFilex.open(file.path);

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text("📅 ${loc.monthlyReport}"),
      ),
      body: Column(
        children: [

          // 🔽 FILTER SECTION
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border.all(
                color: Theme.of(context).dividerColor,
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                Text(
                  loc.selectWorker,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 5),

                DropdownButtonFormField<Worker>(
                  hint: Text(loc.selectWorker),
                  value: selectedWorker,
                  decoration:
                  const InputDecoration(border: InputBorder.none),
                  items: workers.map((w) {
                    return DropdownMenuItem<Worker>(
                      value: w,
                      child: Text(
                        w.name,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedWorker = value;
                    });
                  },
                ),

                const SizedBox(height: 10),

                Row(
                  children: [

                    // 📅 MONTH
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.month,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          DropdownButtonFormField<String>(
                            value: selectedMonth,
                            decoration: const InputDecoration(
                                border: InputBorder.none),
                            items: months.map((m) {
                              return DropdownMenuItem<String>(
                                value: m["num"], // ✅ FIX
                                child: Text(
                                  m["name"]!,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                ), // ✅ FIX
                              );
                            }).toList(),
                            onChanged: (v) {
                              setState(() {
                                selectedMonth = v!;
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 10),

                    // 📆 YEAR
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loc.year,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          DropdownButtonFormField<String>(
                            value: selectedYear,
                            decoration: const InputDecoration(
                                border: InputBorder.none),
                            items: getYears().map((y) {
                              return DropdownMenuItem<String>(
                                value: y,
                                child: Text(
                                  y,
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (v) {
                              setState(() {
                                selectedYear = v!;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 🔍 BUTTON
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [

                // 🔍 FILTER
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    onPressed: filterData,
                    child: Text("🔍 ${loc.filter}"),
                  ),
                ),

                const SizedBox(width: 10),

                // 📊 EXPORT
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Theme.of(context).colorScheme.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    onPressed: entries.isEmpty ? null : exportExcel,
                    child: Text("📊 ${loc.generateExcel}"),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 5),

          // 📋 LIST
          Expanded(
            child: entries.isEmpty
                ? Center(child: Text(loc.noData))
                : ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final e = entries[index];

                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 3,
                  margin: const EdgeInsets.all(8),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [

                        Row(
                          children: [
                            const Icon(Icons.calendar_today,
                                size: 16),
                            const SizedBox(width: 5),
                            Text(
                              e.date,
                              style: const TextStyle(
                                  fontWeight:
                                  FontWeight.bold),
                            ),
                            const Spacer(),

                            // ✏️ EDIT BUTTON
                            IconButton(
                              icon: const Icon(Icons.edit,
                                  color: Colors.blue),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EntriesScreen(
                                      worker: selectedWorker!,
                                      entry: e,
                                    ),
                                  ),
                                ).then((_) => filterData());
                              },
                            )
                          ],
                        ),

                        const SizedBox(height: 5),

                        Row(
                          children: [
                            Text("${loc.pieces}: ${e.pieces}"),
                            const SizedBox(width: 20),
                            Text("₹${e.rate}"),
                            const Spacer(),
                            Text(
                              "= ₹${e.amount}",
                              style: const TextStyle(
                                  color: Colors.blue),
                            ),
                          ],
                        ),

                        const SizedBox(height: 5),
                        Text("${loc.note}: ${e.note ?? ""}"),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // 💰 TOTAL
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            color: Theme.of(context).colorScheme.surface,
            child: Text(
              "${loc.totalAmountText} ₹${getTotalAmount()} (${loc.pieces}: ${getTotalPieces()})",
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          )
        ],
      ),
    );
  }
}
