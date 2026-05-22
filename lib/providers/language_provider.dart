import 'package:flutter/material.dart';
import 'package:translator/translator.dart';

class LanguageProvider with ChangeNotifier {
  Locale _locale = const Locale('en');
  final GoogleTranslator _translator = GoogleTranslator();
  Map<String, String>? _dynamicHindiCache;

  Locale get locale => _locale;

  void toggleLanguage() {
    if (_locale.languageCode == 'en') {
      _locale = const Locale('hi');
    } else {
      _locale = const Locale('en');
    }
    notifyListeners();
  }

  String translate(String key) {
    return _translations[_locale.languageCode]?[key] ?? key;
  }

  String translateDynamicText(String text) {
    if (text.isEmpty) return '';
    if (_locale.languageCode == 'en') return text;
    
    // Quick fallback for web CORS issues so specific names translate correctly
    if (text.toLowerCase() == 'kratik paliwal') return 'क्रतिक पालीवाल';
    if (text.toLowerCase() == 'kratik1') return 'क्रतिक 1';
    
    _dynamicHindiCache ??= {};
    
    // Check cache
    if (_dynamicHindiCache!.containsKey(text)) {
      return _dynamicHindiCache![text]!;
    }
    
    // Prevent multiple calls by setting the default while waiting
    _dynamicHindiCache![text] = text; 
    
    _translator.translate(text, from: 'en', to: 'hi').then((translation) {
      _dynamicHindiCache![text] = translation.text;
      notifyListeners();
    }).catchError((e) {
      debugPrint('Translation error: $e');
    });
    
    return text;
  }

  final Map<String, Map<String, String>> _translations = {
    'en': {
      'app_title': 'Paliwal Doodh Dairy',
      'dashboard': 'Dashboard',
      'customers': 'Customers',
      'daily_log': 'Daily Milk Logging',
      'log_desc': 'Record daily delivery to all customers',
      'total_customers': 'Total Customers',
      'daily_volume': 'Daily Volume',
      'add_customer': 'Add New Customer',
      'edit_customer': 'Edit Customer',
      'delete_customer': 'Delete Customer',
      'log_missed': 'Log Missed Delivery',
      'payment_due': 'Total Payment Due',
      'milk_amount': 'Milk Amount',
      'prev_balance': 'Prev. Balance',
      'absent': 'Absent',
      'done': 'Done',
      'confirm_delivery': 'Confirm Delivery',
      'search_customer': 'Search customer...',
      'save': 'Save',
      'cancel': 'Cancel',
      'record_not_found': 'No delivery records for this month.',
      'logged': 'Already Logged',
      'authorized_email': 'Enter authorized email to access',
      'login': 'Login',
      'reports': 'Reports',
      'settings': 'Settings',
      'monthly_billing': 'Monthly Billing',
      'daily_qty': 'Daily Qty',
      'price_per_l': 'Price/Liter',
      'opening_balance': 'Opening Balance',
      'full_name': 'Full Name',
      'hindi_name': 'Name in Hindi',
      'phone_number': 'Phone Number',
      'address_en': 'Address (English)',
      'address_hi': 'Address in Hindi',
      'save_customer': 'Save Customer',
      'not_logged': 'Add customers to start logging.',
      'monthly_bill_title': 'MONTHLY MILK BILL',
      'rate': 'Rate',
      'total_qty': 'Total Milk Quantity',
      'liters': 'Liters',
      'monthly_total': 'Total Monthly Price',
      'auth_sig': 'Authorized Signature',
      'confirm_delete_title': 'Delete Customer?',
      'confirm_delete_msg': 'Are you sure you want to delete this customer? All their records will be permanently removed.',
      'delete': 'Delete',
      'quick_actions': 'Quick Actions',
      'company_bills': 'Company Bills',
      'company_name': 'Company Name',
      'bill_amount': 'Bill Amount',
      'unpaid': 'Unpaid',
      'paid': 'Paid',
      'add_bill': 'Add New Bill',
      'view_bill': 'View Bill',
      'select_image': 'Select Bill Image',
      'bill_date': 'Bill Date',
      'mark_paid': 'Mark as Paid',
      'mark_unpaid': 'Mark as Unpaid',
      'companies': 'Companies',
      'search_company': 'Search company...',
      'add_company': 'Add Company',
      'amount_due': 'Amount Due',
      'quick actions': 'Quick Actions',
      'all': 'All',
      'this_week': 'This Week',
      'this_month': 'This Month',
      'select_milk_type': 'Select Milk Type',
      'select_image_source': 'Select Image Source',
      'camera': 'Camera',
      'gallery': 'Gallery',
    },
    'hi': {
      'app_title': 'पालीवाल दूध डेयरी',
      'dashboard': 'डैशबोर्ड',
      'customers': 'ग्राहक',
      'daily_log': 'दैनिक दूध लॉगिंग',
      'log_desc': 'सभी ग्राहकों को दैनिक वितरण रिकॉर्ड करें',
      'total_customers': 'कुल ग्राहक',
      'daily_volume': 'दैनिक मात्रा',
      'add_customer': 'नया ग्राहक जोड़ें',
      'edit_customer': 'ग्राहक संपादित करें',
      'delete_customer': 'ग्राहक हटाएँ',
      'log_missed': 'छूटी हुई डिलीवरी दर्ज करें',
      'payment_due': 'कुल भुगतान बकाया',
      'milk_amount': 'दूध की राशि',
      'prev_balance': 'पिछला बकाया',
      'absent': 'अनुपस्थित',
      'done': 'पूर्ण',
      'confirm_delivery': 'डिलीवरी की पुष्टि करें',
      'search_customer': 'ग्राहक खोजें...',
      'save': 'सहेजें',
      'cancel': 'रद्द करें',
      'record_not_found': 'इस महीने के लिए कोई डिलीवरी रिकॉर्ड नहीं है।',
      'logged': 'पहले से दर्ज',
      'authorized_email': 'पहुँचने के लिए अधिकृत ईमेल दर्ज करें',
      'login': 'लॉगिन',
      'reports': 'रिपोर्ट्स',
      'settings': 'सेटिंग्स',
      'monthly_billing': 'मासिक बिलिंग',
      'daily_qty': 'दैनिक मात्रा',
      'price_per_l': 'मूल्य/लीटर',
      'opening_balance': 'पिछला बकाया',
      'full_name': 'पूरा नाम',
      'hindi_name': 'हिंदी में नाम',
      'phone_number': 'फ़ोन नंबर',
      'address_en': 'पता (अंग्रेजी)',
      'address_hi': 'हिंदी में पता',
      'save_customer': 'ग्राहक सहेजें',
      'not_logged': 'दैनिक लॉगिंग शुरू करने के लिए ग्राहक जोड़ें।',
      'monthly_bill_title': 'मासिक दूध बिल',
      'rate': 'दर',
      'total_qty': 'कुल मात्रा (दूध)',
      'liters': 'लीटर',
      'monthly_total': 'मासिक कुल मूल्य',
      'auth_sig': 'अधिकृत हस्ताक्षर',
      'confirm_delete_title': 'ग्राहक हटाएं?',
      'confirm_delete_msg': 'क्या आप वाकई इस ग्राहक को हटाना चाहते हैं? उनके सभी रिकॉर्ड स्थायी रूप से हटा दिए जाएंगे।',
      'delete': 'हटाएं',
      'quick_actions': 'त्वरित कार्य',
      'company_bills': 'कंपनी के बिल',
      'company_name': 'कंपनी का नाम',
      'bill_amount': 'बिल की राशि',
      'unpaid': 'अवैतनिक',
      'paid': 'भुगतान किया गया',
      'add_bill': 'नया बिल जोड़ें',
      'view_bill': 'बिल देखें',
      'select_image': 'बिल की फोटो चुनें',
      'bill_date': 'बिल की तारीख',
      'mark_paid': 'भुगतान किया गया मार्क करें',
      'mark_unpaid': 'अवैतनिक मार्क करें',
      'companies': 'कंपनियां',
      'search_company': 'कंपनी खोजें...',
      'add_company': 'कंपनी जोड़ें',
      'amount_due': 'बकाया राशि',
      'quick actions': 'त्वरित कार्य',
      'all': 'सभी',
      'this_week': 'इस सप्ताह',
      'this_month': 'इस महीने',
      'select_milk_type': 'दूध का प्रकार चुनें',
      'select_image_source': 'फोटो कहाँ से चुनें?',
      'camera': 'कैमरा',
      'gallery': 'गेलरी',
    }
  };
}
