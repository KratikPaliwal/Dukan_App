import 'package:cloud_firestore/cloud_firestore.dart';

class Payment {
  final String id;
  final String customerId;
  final double amount;
  final DateTime date;
  final String note;

  Payment({
    required this.id,
    required this.customerId,
    required this.amount,
    required this.date,
    this.note = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'customerId': customerId,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'note': note,
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map, String documentId) {
    return Payment(
      id: documentId,
      customerId: map['customerId'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      date: (map['date'] as Timestamp? ?? Timestamp.now()).toDate(),
      note: map['note'] ?? '',
    );
  }
}
