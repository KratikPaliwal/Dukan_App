import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/customer.dart';
import '../models/milk_entry.dart';
import 'database_service.dart';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';

class SeedService {
  final DatabaseService _db = DatabaseService();
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Future<void> seedDatabaseIfEmpty() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    
    // Check if some customers exist
    final snapshot = await _db.getCustomers().first;
    if (snapshot.isNotEmpty) return;

    final dummyCustomers = [
      {'name': 'Rahul Sharma', 'nameHi': 'राहुल शर्मा', 'phone': '9876543210', 'address': 'Flat 202, Sunshine Apts', 'addressHi': 'फ्लैट 202, सनशाइन अपार्ट्स', 'qty': 1.5, 'price': 64.0},
      {'name': 'Priya Patel', 'nameHi': 'प्रिया पटेल', 'phone': '9123456789', 'address': 'B-12, Green Valley', 'addressHi': 'बी-12, ग्रीन वैली', 'qty': 2.0, 'price': 64.0},
      {'name': 'Amit Kumar', 'nameHi': 'अमित कुमार', 'phone': '9988776655', 'address': 'Lane 4, Model Town', 'addressHi': 'लेन 4, मॉडल टाउन', 'qty': 1.0, 'price': 60.0},
      {'name': 'Suresh Reddy', 'nameHi': 'सुरेश रेड्डी', 'phone': '8877665544', 'address': 'House 15, Lake View', 'addressHi': 'हाउस 15, लेक व्यू', 'qty': 3.0, 'price': 62.0},
      {'name': 'Ananya Singh', 'nameHi': 'अनन्या सिंह', 'phone': '7788990011', 'address': '4th Floor, Skyline Residency', 'addressHi': 'चौथी मंजिल, स्काईलाइन रेजीडेंसी', 'qty': 0.5, 'price': 68.0},
      {'name': 'Deepak Gupta', 'nameHi': 'दीपक गुप्ता', 'phone': '6655443322', 'address': 'Plot 42, Sector 15', 'addressHi': 'प्लॉट 42, सेक्टर 15', 'qty': 2.5, 'price': 62.0}
    ];

    final now = DateTime.now();
    final batch = _firestore.batch();
    final uid = user.uid;

    for (var c in dummyCustomers) {
      final customerDoc = _firestore.collection('users').doc(uid).collection('customers').doc();
      final customerId = customerDoc.id;
      
      final customer = Customer(
        id: customerId,
        name: c['name'] as String,
        nameHindi: c['nameHi'] as String,
        phone: c['phone'] as String,
        address: c['address'] as String,
        addressHindi: c['addressHi'] as String,
        dailyQuantity: c['qty'] as double,
        pricePerLiter: c['price'] as double,
        createdAt: now.subtract(const Duration(days: 60)),
      );

      batch.set(customerDoc, customer.toMap());

      // Add entries for the last 15 days to show billing
      for (int i = 0; i < 15; i++) {
        final entryDate = now.subtract(Duration(days: i));
        final dateOnly = DateTime(entryDate.year, entryDate.month, entryDate.day);
        
        // Randomly mark some days as absent (10% chance)
        final bool isAbsent = Random().nextDouble() < 0.1;
        
        final entry = MilkEntry(
          id: '',
          customerId: customerId,
          date: dateOnly,
          quantity: isAbsent ? 0.0 : (c['qty'] as double),
          pricePerLiter: c['price'] as double,
          status: isAbsent ? 'not_delivered' : 'delivered',
        );
        
        final entryDoc = _firestore.collection('users').doc(uid).collection('milk_entries').doc();
        batch.set(entryDoc, {
          ...entry.toMap(),
          'date': Timestamp.fromDate(dateOnly),
        });
      }
    }
    
    await batch.commit();
  }
}
