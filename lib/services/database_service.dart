import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/customer.dart';
import '../models/milk_entry.dart';
import '../models/payment.dart';
import '../models/company_bill.dart';

import 'dart:io';
import 'dart:convert';
import '../models/company.dart';

class DatabaseService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  
  String get _uid {
    try {
      return FirebaseAuth.instance.currentUser?.uid ?? 'anonymous';
    } catch (e) {
      debugPrint('Auth error: $e');
      return 'anonymous';
    }
  }

  // --- Customer Operations ---

  Stream<List<Customer>> getCustomers() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('customers')
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Customer.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<String> addCustomer(Customer customer) async {
    final ref = await _db
        .collection('users')
        .doc(_uid)
        .collection('customers')
        .add(customer.toMap());
    return ref.id;
  }

  Future<void> updateCustomer(Customer customer) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('customers')
        .doc(customer.id)
        .update(customer.toMap());
  }

  Future<void> deleteCustomer(String id) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('customers')
        .doc(id)
        .delete();
  }

  Future<int> bulkUpdateCustomerPrice(double oldPrice, double newPrice) async {
    final snapshot = await _db
        .collection('users')
        .doc(_uid)
        .collection('customers')
        .where('pricePerLiter', isEqualTo: oldPrice)
        .get();

    if (snapshot.docs.isEmpty) return 0;

    final batch = _db.batch();
    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {'pricePerLiter': newPrice});
    }
    
    await batch.commit();
    return snapshot.docs.length;
  }

  // --- Milk Entry Operations ---

  Future<void> addMilkEntry(MilkEntry entry) async {
    // Check if entry for this customer on this date already exists
    final dateOnly = DateTime(entry.date.year, entry.date.month, entry.date.day);
    final snapshot = await _db
        .collection('users')
        .doc(_uid)
        .collection('milk_entries')
        .where('customerId', isEqualTo: entry.customerId)
        .where('date', isEqualTo: Timestamp.fromDate(dateOnly))
        .get();

    final entryData = entry.toMap();
    entryData['date'] = Timestamp.fromDate(dateOnly);

    if (snapshot.docs.isNotEmpty) {
      // Update existing
      await snapshot.docs.first.reference.update(entryData);
    } else {
      // Add new
      await _db
          .collection('users')
          .doc(_uid)
          .collection('milk_entries')
          .add(entryData);
    }
  }

  Stream<List<MilkEntry>> getAllEntries(String customerId) {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('milk_entries')
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => MilkEntry.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  Stream<List<MilkEntry>> getDailyEntries(DateTime date) {
    final dateOnly = DateTime(date.year, date.month, date.day);
    return _db
        .collection('users')
        .doc(_uid)
        .collection('milk_entries')
        .where('date', isEqualTo: Timestamp.fromDate(dateOnly))
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MilkEntry.fromMap(doc.data(), doc.id))
            .toList());
  }

  Stream<List<MilkEntry>> getAllUserEntries() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('milk_entries')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map((doc) => MilkEntry.fromMap(doc.data(), doc.id))
              .toList();
        });
  }

  Future<void> recordPayment(String customerId, double amountPaid) async {
    final batch = _db.batch();
    
    // 1. Update customer balance
    final customerRef = _db.collection('users').doc(_uid).collection('customers').doc(customerId);
    batch.update(customerRef, {
      'previousBalance': FieldValue.increment(-amountPaid),
    });

    // 2. Create payment record
    final paymentData = Payment(
      id: '', 
      customerId: customerId, 
      amount: amountPaid, 
      date: DateTime.now()
    ).toMap();
    
    final paymentRef = _db.collection('users').doc(_uid).collection('payments').doc();
    batch.set(paymentRef, paymentData);

    await batch.commit();
  }

  Stream<List<Payment>> getPayments(String customerId) {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('payments')
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Payment.fromMap(doc.data(), doc.id))
            .toList());
  }

  Stream<List<Customer>> getSiblings(String phone) {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('customers')
        .where('phone', isEqualTo: phone)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Customer.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<void> archiveOldRecords(String customerId, DateTime monthDate) async {
    final batch = _db.batch();
    final customerRef = _db.collection('users').doc(_uid).collection('customers').doc(customerId);
    
    // Set to the exact end of the specific month
    DateTime lastDayOfMonth = DateTime(monthDate.year, monthDate.month + 1, 0, 23, 59, 59); 

    final snapshot = await _db
        .collection('users')
        .doc(_uid)
        .collection('milk_entries')
        .where('customerId', isEqualTo: customerId)
        .get();

    double rolledUpAmount = 0.0;
    List<DocumentSnapshot> docsToDelete = [];

    for (var doc in snapshot.docs) {
      final data = doc.data();
      final date = (data['date'] as Timestamp).toDate();
      
      if (date.isBefore(lastDayOfMonth) || date.isAtSameMomentAs(lastDayOfMonth)) {
        final qty = (data['quantity'] ?? 0.0).toDouble();
        final price = (data['pricePerLiter'] ?? 0.0).toDouble();
        rolledUpAmount += (qty * price);
        docsToDelete.add(doc);
        batch.delete(doc.reference);
      }
    }

    if (docsToDelete.isNotEmpty) {
      batch.update(customerRef, {
        'previousBalance': FieldValue.increment(rolledUpAmount),
        'paidUntil': Timestamp.fromDate(lastDayOfMonth),
      });
      await batch.commit();
    }
  }

  // --- Settings Operations ---

  Future<Map<String, double>> getMilkPrices() async {
    final doc = await _db.collection('users').doc(_uid).collection('settings').doc('milk_prices').get();
    
    final defaultPrices = {
      'sada': 64.0,
      'pivar doodh': 70.0,
      'gaay': 55.0,
      'saachi': 60.0,
    };

    if (!doc.exists || doc.data() == null || doc.data()!.isEmpty) {
      return defaultPrices;
    }
    
    return doc.data()!.map((key, value) => MapEntry(key, (value as num).toDouble()));
  }

  Future<void> updateMilkPrices(Map<String, double> prices) async {
    await _db.collection('users').doc(_uid).collection('settings').doc('milk_prices').set(prices);
  }

  // --- Company Operations ---

  Stream<List<Company>> getCompanies() {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('companies')
        .orderBy('name')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Company.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<String> addCompany(Company company) async {
    final ref = await _db
        .collection('users')
        .doc(_uid)
        .collection('companies')
        .add(company.toMap());
    return ref.id;
  }

  Future<void> updateCompany(Company company) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('companies')
        .doc(company.id)
        .update(company.toMap());
  }

  Future<void> deleteCompany(String id) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('companies')
        .doc(id)
        .delete();
  }

  // --- Company Bill Operations ---

  Stream<List<CompanyBill>> getCompanyBills(String companyName) {
    return _db
        .collection('users')
        .doc(_uid)
        .collection('company_bills')
        .where('companyName', isEqualTo: companyName)
        .snapshots()
        .map((snapshot) {
          final bills = snapshot.docs
              .map((doc) => CompanyBill.fromMap(doc.data(), doc.id))
              .toList();
          // Sort locally to avoid requiring a composite index in Firestore
          bills.sort((a, b) => b.date.compareTo(a.date));
          return bills;
        });
  }

  Future<void> addCompanyBill(CompanyBill bill) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('company_bills')
        .add(bill.toMap());
  }

  Future<void> updateCompanyBill(CompanyBill bill) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('company_bills')
        .doc(bill.id)
        .update(bill.toMap());
  }

  Future<void> deleteCompanyBill(String id) async {
    await _db
        .collection('users')
        .doc(_uid)
        .collection('company_bills')
        .doc(id)
        .delete();
  }

  Future<String> uploadBillImage(File imageFile) async {
    try {
      if (!await imageFile.exists()) {
        throw Exception('File does not exist');
      }

      debugPrint('Converting image to Base64...');
      final bytes = await imageFile.readAsBytes();
      
      // Check size (Firestore limit is 1MB per doc, so Base64 should be < 1MB)
      // Base64 is ~33% larger than raw bytes
      if (bytes.lengthInBytes > 700000) {
        debugPrint('Warning: Image is quite large (${bytes.lengthInBytes} bytes)');
      }
      
      final base64String = base64Encode(bytes);
      // Return a Data URI so the app can display it using Image.network or similar
      return 'data:image/jpeg;base64,$base64String';
    } catch (e) {
      debugPrint('Error converting image to Base64: $e');
      rethrow;
    }
  }
}
