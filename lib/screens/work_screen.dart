import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/worker_model.dart';
import 'give_work_screen.dart';
import 'entries_screen.dart';
import '../l10n/generated/app_localizations.dart';

class WorkScreen extends StatefulWidget {
  final Worker worker;

  const WorkScreen({super.key, required this.worker});

  @override
  State<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends State<WorkScreen> {
  List<Map<String, dynamic>> pending = [];

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    final data =
    await DBHelper.instance.getPendingWork(widget.worker.id!);

    setState(() {
      pending = data;
    });
  }

  void completeWork(Map<String, dynamic> work) async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EntriesScreen(
          worker: widget.worker,
          workId: work['id'],
          givenPieces: work['given_pieces'],
        ),
      ),
    ).then((_) => loadData());
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.worker.name),
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GiveWorkScreen(worker: widget.worker),
            ),
          ).then((_) => loadData());
        },
        child: const Icon(Icons.add),
      ),

      body: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [

            Text(
              loc.pendingWorks,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Expanded(
              child: pending.isEmpty
                  ? Center(child: Text(loc.giveWorkHint))
                  : ListView.builder(
                itemCount: pending.length,
                itemBuilder: (_, i) {
                  final w = pending[i];

                  String estDisplay = '';
                  try {
                    final estRaw = w['estimated_date']?.toString() ?? '';
                    if (estRaw.isNotEmpty) {
                      final dt = DateTime.parse(estRaw);
                      final date = dt.toString().substring(0, 10);
                      final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
                      final minute = dt.minute.toString().padLeft(2, '0');
                      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
                      final time = '${hour12.toString().padLeft(2, '0')}:$minute $ampm';
                      estDisplay = '$date $time';
                    }
                  } catch (_) {
                    estDisplay = w['estimated_date']?.toString() ?? '';
                  }

                  final note = (w['note'] ?? '').toString();
                  final rateVal = w['rate'];
                  final rateDisplay = rateVal == null || rateVal.toString().isEmpty
                      ? ''
                      : '${loc.rate}: ₹${rateVal.toString()}';

                  return Card(
                    child: ListTile(
                      title: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${loc.pieces}: ${w['given_pieces']}'),
                              if (rateDisplay.isNotEmpty) Text(rateDisplay),
                            ],
                          ),
                          if (note.isNotEmpty) ...[
                            Text('${loc.note}: $note'),
                          ],
                          Text('${loc.date}: ${w['given_date']}'),
                          Text('${loc.estimatedDate}: $estDisplay'),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () => completeWork(w),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}