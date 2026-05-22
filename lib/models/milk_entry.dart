import 'package:cloud_firestore/cloud_firestore.dart';

class MilkEntry {
  final String id;
  final String customerId;
  final DateTime date;
  final double quantity;
  final double pricePerLiter;
  final String status; // 'delivered', 'not_delivered', 'extra'

  MilkEntry({
    required this.id,
    required this.customerId,
    required this.date,
    required this.quantity,
    required this.pricePerLiter,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'customerId': customerId,
      'date': Timestamp.fromDate(date),
      'quantity': quantity,
      'pricePerLiter': pricePerLiter,
      'status': status,
    };
  }

  factory MilkEntry.fromMap(Map<String, dynamic> map, String documentId) {
    return MilkEntry(
      id: documentId,
      customerId: map['customerId'] ?? '',
      date: (map['date'] as Timestamp? ?? Timestamp.now()).toDate(),
      quantity: (map['quantity'] ?? 0.0).toDouble(),
      pricePerLiter: (map['pricePerLiter'] ?? 0.0).toDouble(),
      status: map['status'] ?? 'delivered',
    );
  }
}
