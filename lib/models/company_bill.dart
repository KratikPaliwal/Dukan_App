import 'package:cloud_firestore/cloud_firestore.dart';

class CompanyBill {
  final String id;
  final String companyName;
  final double amount;
  final DateTime date;
  final String? imageUrl;
  final bool isPaid;

  CompanyBill({
    required this.id,
    required this.companyName,
    required this.amount,
    required this.date,
    this.imageUrl,
    this.isPaid = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'companyName': companyName,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'imageUrl': imageUrl,
      'isPaid': isPaid,
    };
  }

  factory CompanyBill.fromMap(Map<String, dynamic> map, String id) {
    return CompanyBill(
      id: id,
      companyName: map['companyName'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      date: (map['date'] as Timestamp).toDate(),
      imageUrl: map['imageUrl'],
      isPaid: map['isPaid'] ?? false,
    );
  }

  CompanyBill copyWith({
    String? id,
    String? companyName,
    double? amount,
    DateTime? date,
    String? imageUrl,
    bool? isPaid,
  }) {
    return CompanyBill(
      id: id ?? this.id,
      companyName: companyName ?? this.companyName,
      amount: amount ?? this.amount,
      date: date ?? this.date,
      imageUrl: imageUrl ?? this.imageUrl,
      isPaid: isPaid ?? this.isPaid,
    );
  }
}
