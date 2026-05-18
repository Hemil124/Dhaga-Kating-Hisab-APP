class Entry {
  final int? id;
  final int workerId;
  final int pieces;
  final double rate;
  final double amount;
  final String date;
  final String? note;

  Entry({
    this.id,
    required this.workerId,
    required this.pieces,
    required this.rate,
    required this.amount,
    required this.date,
    this.note,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'worker_id': workerId,
      'pieces': pieces,
      'rate': rate,
      'amount': amount,
      'date': date,
      'note': note,
    };
  }

  factory Entry.fromMap(Map<String, dynamic> map) {
    return Entry(
      id: map['id'],
      workerId: map['worker_id'],
      pieces: map['pieces'],
      rate: map['rate'],
      amount: map['amount'],
      date: map['date'],
      note: map['note'],
    );
  }
}