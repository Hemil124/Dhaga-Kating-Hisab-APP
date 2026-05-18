import 'package:flutter/material.dart';
import '../database/db_helper.dart';
import '../models/worker_model.dart';

class GiveWorkScreen extends StatefulWidget {
  final Worker worker;

  const GiveWorkScreen({super.key, required this.worker});

  @override
  State<GiveWorkScreen> createState() => _GiveWorkScreenState();
}

class _GiveWorkScreenState extends State<GiveWorkScreen> {
  final piecesController = TextEditingController();
  final rateController = TextEditingController();
  final noteController = TextEditingController();

  DateTime givenDate = DateTime.now();
  DateTime estimatedDate = DateTime.now();

  Future<void> saveWork() async {
    if (piecesController.text.trim().isEmpty ||
        rateController.text.trim().isEmpty ||
        noteController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("All fields required")),
      );
      return;
    }

    int pieces;
    double rate;
    try {
      pieces = int.parse(piecesController.text.trim());
      rate = double.parse(rateController.text.trim());
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid number format")),
      );
      return;
    }

    // ensure estimatedDate is not before now
    if (estimatedDate.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Estimated date/time must be now or future")),
      );
      return;
    }

    final insertedId = await DBHelper.instance.insertWork({
      "worker_id": widget.worker.id,
      "given_pieces": pieces,
      "completed_pieces": 0,
      "given_date": givenDate.toString().substring(0, 10),
      "return_date": "",
      "estimated_date": estimatedDate.toString(),
      "status": "pending",
      "rate": rate,
      "note": noteController.text.trim(),
    });


    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Work Assigned")),
    );

    final workMap = {
      'id': insertedId,
      'worker_id': widget.worker.id,
      'given_pieces': pieces,
      'completed_pieces': 0,
      'given_date': givenDate.toString().substring(0, 10),
      'return_date': '',
      'estimated_date': estimatedDate.toString(),
      'status': 'pending',
      'rate': rate,
      'note': noteController.text.trim(),
    };

    Navigator.pop(context, workMap);
  }

  Future<void> pickDate(bool isEstimated) async {
    if (!isEstimated) {
      DateTime? picked = await showDatePicker(
        context: context,
        initialDate: givenDate,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(), // given date must be <= today
      );

      if (picked != null) {
        setState(() {
          givenDate = DateTime(picked.year, picked.month, picked.day);
        });
      }
      return;
    }

    // Estimated date: allow today or future with a time component
    DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: estimatedDate.isBefore(DateTime.now()) ? DateTime.now() : estimatedDate,
      firstDate: DateTime.now(), // estimated must be >= today
      lastDate: DateTime(2100),
    );

    if (pickedDate == null) return;

    TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(estimatedDate),
    );

    if (pickedTime == null) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (combined.isBefore(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Estimated date/time must be now or in the future')),
      );
      return;
    }

    setState(() {
      estimatedDate = combined;
    });
  }

  String _formatDateTime12(DateTime dt) {
    final date = dt.toString().substring(0, 10);
    final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$date ${hour12.toString().padLeft(2, '0')}:$minute $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.worker.name),
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [

            // 📦 PIECES
            TextField(
              controller: piecesController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: "Enter pieces",
                labelText: "Pieces",
                prefixIcon: const Icon(Icons.inventory),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 💰 RATE
            TextField(
              controller: rateController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: "Enter rate",
                labelText: "Rate",
                prefixIcon: const Icon(Icons.currency_rupee),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 📝 NOTE
            TextField(
              controller: noteController,
              decoration: InputDecoration(
                hintText: "Enter description",
                labelText: "Note",
                prefixIcon: const Icon(Icons.edit_note_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // 📅 GIVEN DATE
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: Text('Given Date: ${givenDate.toString().substring(0, 10)}'),
              onTap: () => pickDate(false),
            ),

            // ⏱️ ESTIMATED DATE & TIME
            ListTile(
              leading: const Icon(Icons.timer),
              title: Text('Estimated: ${_formatDateTime12(estimatedDate)}'),
              onTap: () => pickDate(true),
            ),

            const SizedBox(height: 20),

            // 🔘 SAVE
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: saveWork,
                child: const Text("Save Work"),
              ),
            )
            ,
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
