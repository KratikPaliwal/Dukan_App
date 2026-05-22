import 'package:cloud_firestore/cloud_firestore.dart';

class Customer {
  final String id;
  final String name;
  final String nameHindi;
  final String phone;
  final String address;
  final String addressHindi;
  final double dailyQuantity;
  final double pricePerLiter;
  final String milkType;
  final double previousBalance;
  final DateTime createdAt;
  final DateTime? paidUntil;

  Customer({
    required this.id,
    required this.name,
    required this.nameHindi,
    required this.phone,
    required this.address,
    required this.addressHindi,
    required this.dailyQuantity,
    required this.pricePerLiter,
    this.milkType = '',
    this.previousBalance = 0.0,
    required this.createdAt,
    this.paidUntil,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'nameHindi': nameHindi,
      'phone': phone,
      'address': address,
      'addressHindi': addressHindi,
      'dailyQuantity': dailyQuantity,
      'pricePerLiter': pricePerLiter,
      'milkType': milkType,
      'previousBalance': previousBalance,
      'createdAt': Timestamp.fromDate(createdAt),
      'paidUntil': paidUntil != null ? Timestamp.fromDate(paidUntil!) : null,
    };
  }

  factory Customer.fromMap(Map<String, dynamic> map, String documentId) {
    return Customer(
      id: documentId,
      name: map['name'] ?? '',
      nameHindi: map['nameHindi'] ?? map['nameHi'] ?? '',
      phone: map['phone'] ?? '',
      address: map['address'] ?? '',
      addressHindi: map['addressHindi'] ?? map['addressHi'] ?? '',
      dailyQuantity: (map['dailyQuantity'] ?? 0.0).toDouble(),
      pricePerLiter: (map['pricePerLiter'] ?? 0.0).toDouble(),
      milkType: map['milkType'] ?? '',
      previousBalance: (map['previousBalance'] ?? 0.0).toDouble(),
      createdAt: (map['createdAt'] as Timestamp? ?? Timestamp.now()).toDate(),
      paidUntil: map['paidUntil'] != null ? (map['paidUntil'] as Timestamp).toDate() : null,
    );
  }
}
