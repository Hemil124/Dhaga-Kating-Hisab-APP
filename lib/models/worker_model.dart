class Worker {
  final int? id;
  final String name;
  final String? phone;
  final String? address;

  Worker({
    this.id,
    required this.name,
    this.phone,
    this.address,
  });

  // Convert to Map (for DB)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'address': address,
    };
  }

  // Convert from Map (from DB)
  factory Worker.fromMap(Map<String, dynamic> map) {
    return Worker(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      address: map['address'],
    );
  }
}