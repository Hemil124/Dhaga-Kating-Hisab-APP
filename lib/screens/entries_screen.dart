import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/entry_model.dart';
import '../models/worker_model.dart';
import '../l10n/generated/app_localizations.dart';

class EntriesScreen extends StatefulWidget {
  final Worker worker;
  final int? workId;
  final int? givenPieces;
  final Entry? entry;

  const EntriesScreen({super.key, required this.worker, this.workId,
    this.givenPieces,this.entry});

  @override
  State<EntriesScreen> createState() => _EntriesScreenState();
}

class _EntriesScreenState extends State<EntriesScreen> {
  List<Entry> entries = [];
  Entry? selectedEntry;

  final piecesController = TextEditingController();
  final rateController = TextEditingController();
  final noteController = TextEditingController();

  DateTime selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    loadEntries();

    // 🔥 auto fill when coming from work or editing an entry
    if (widget.entry != null) {
      selectedEntry = widget.entry;
      piecesController.text = widget.entry!.pieces.toString();
      rateController.text = widget.entry!.rate.toString();
      selectedDate = DateTime.parse(widget.entry!.date);
      noteController.text = widget.entry!.note ?? "";
    }

    // If this screen was opened to complete a pending work, prefill fields
    if (widget.workId != null) {
      // Prefill pieces from the provided givenPieces if available
      if (widget.givenPieces != null) {
        piecesController.text = widget.givenPieces.toString();
      }

      // Try to load work details (rate, note) from DB
      DBHelper.instance.getPendingWork(widget.worker.id!).then((list) {
        try {
          final work = list.firstWhere((w) => w['id'] == widget.workId);
          final rateVal = work['rate'];
          final noteVal = work['note'];

          setState(() {
            if (rateVal != null) {
              rateController.text = rateVal.toString();
            }
            if (noteVal != null) {
              noteController.text = noteVal.toString();
            }
          });
        } catch (_) {
          // no-op if work not found
        }
      });
    }
  }

  // 🔄 Load entries
  Future<void> loadEntries() async {
    final data = await DBHelper.instance.getEntries(widget.worker.id!);
    setState(() {
      entries = data.map((e) => Entry.fromMap(e)).toList();
    });
  }

  void setEntryForEdit(Entry e) {
    selectedEntry = e;
    piecesController.text = e.pieces.toString();
    rateController.text = e.rate.toString();
    noteController.text = e.note ?? "";
    selectedDate = DateTime.parse(e.date);
  }

  Future<void> saveEntry() async {
    if (piecesController.text.isEmpty ||
        rateController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.allFieldsRequired)),
      );
      return;
    }

    int pieces = int.parse(piecesController.text);
    double rate = double.parse(rateController.text);
    double amount = pieces * rate;

    String date = selectedDate.toString().substring(0, 10);

    // If editing an existing entry, update it instead of inserting a new one
    if (selectedEntry != null) {
      await DBHelper.instance.updateEntry(selectedEntry!.id!, {
        'pieces': pieces,
        'rate': rate,
        'amount': amount,
        'date': date,
        'note': noteController.text.trim(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.entryUpdated)),
      );

      Navigator.pop(context, true);
      return;
    }

    // ✅ 1. INSERT INTO ENTRY TABLE (new entry)
    final insertedId = await DBHelper.instance.insertEntry({
      'worker_id': widget.worker.id,
      'pieces': pieces,
      'rate': rate,
      'amount': amount,
      'date': date,
      'note': noteController.text.trim(),
    });

    // ✅ 2. UPDATE WORK TABLE (when completing a pending work)
    if (widget.workId != null) {
      await DBHelper.instance.updateWork(widget.workId!, {
        'completed_pieces': pieces,
        'return_date': date,
        'status': 'completed',
      });
      // notification cancellation removed — no-op
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.workCompleted)),
    );

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(selectedEntry == null ? loc.collectWorkEntry : loc.updateWorkEntry),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(20),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              widget.worker.name,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onBackground,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // 🧾 ENTRY FORM
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: [
                TextField(
                  controller: piecesController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: loc.enterPieces,
                    labelText: loc.pieces,
                    prefixIcon: const Icon(Icons.inventory),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rateController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: loc.enterRate,
                    labelText: loc.rate,
                    prefixIcon: const Icon(Icons.currency_rupee),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteController,
                  decoration: InputDecoration(
                    hintText: loc.enterNote,
                    labelText: loc.note,
                    prefixIcon: const Icon(Icons.edit_note_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // 📅 Date
                GestureDetector(
                  onTap: () async {
                    DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );

                    if (picked != null) {
                      if (picked.isAfter(DateTime.now())) return;

                      setState(() {
                        selectedDate = picked;
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month),
                        const SizedBox(width: 10),
                        Text(
                          selectedDate.toString().substring(0, 10),
                          style: const TextStyle(fontSize: 16),
                        ),
                        const Spacer(),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: saveEntry,
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          backgroundColor: Colors.blue,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: Text(
                          selectedEntry == null
                              ? (widget.workId != null ? loc.completeWorkBtn : loc.addEntryBtn)
                              : loc.updateWorkEntryBtn,
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
