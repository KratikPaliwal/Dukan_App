import 'package:flutter/material.dart';
import 'dart:ui';
import '../models/customer.dart';
import '../models/milk_entry.dart';
import '../services/database_service.dart';
import '../services/seed_service.dart';
import 'add_customer_screen.dart';
import 'customer_detail_screen.dart';
import 'daily_entry_screen.dart';
import '../providers/language_provider.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/pdf_service.dart';
import 'pdf_preview_screen.dart';
import '../theme/app_theme.dart';
import 'companies_screen.dart';

class DairyHomeScreen extends StatefulWidget {
  const DairyHomeScreen({super.key});

  @override
  State<DairyHomeScreen> createState() => _DairyHomeScreenState();
}

class _DairyHomeScreenState extends State<DairyHomeScreen> {
  final DatabaseService _db = DatabaseService();
  int _currentIndex = 0;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _initSeeding();
  }

  Future<void> _initSeeding() async {
    await SeedService().seedDatabaseIfEmpty();
    if (mounted) setState(() {}); // Refresh after seeding
  }


  @override
  Widget build(BuildContext context) {
    final lp = Provider.of<LanguageProvider>(context);

    return StreamBuilder<List<MilkEntry>>(
      stream: _db.getAllUserEntries(),
      builder: (context, entriesSnapshot) {
        final allEntries = entriesSnapshot.data ?? [];
        
        return StreamBuilder<List<Customer>>(
          stream: _db.getCustomers(),
          builder: (context, customersSnapshot) {
            final customers = customersSnapshot.data ?? [];
            
            return Scaffold(
              extendBodyBehindAppBar: true,
              extendBody: true,
              backgroundColor: AppTheme.scaffoldBg,
              appBar: _currentIndex == 2 ? null : _buildAppBar(lp),
              body: [
                _buildDashboard(lp, customers, allEntries),
                _buildCustomerList(lp, customers, allEntries),
                const CompaniesScreen(),
              ][_currentIndex],
              floatingActionButton: _currentIndex == 1 
                ? FloatingActionButton.extended(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddCustomerScreen()),
                    ),
                    icon: const Icon(Icons.add),
                    label: Text(lp.translate('add_customer')),
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                  )
                : null,
              bottomNavigationBar: _buildBottomNav(lp),
            );
          }
        );
      }
    );
  }

  PreferredSizeWidget _buildAppBar(LanguageProvider lp) {
    return AppBar(
      backgroundColor: AppTheme.cardBg.withValues(alpha: 0.75),
      elevation: 0,
      flexibleSpace: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
          child: Container(color: Colors.transparent),
        ),
      ),
      centerTitle: false,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'P',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              lp.translate('app_title'),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 22,
                color: AppTheme.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton.icon(
          onPressed: () => lp.toggleLanguage(),
          icon: const Icon(Icons.language, size: 18),
          label: Text(lp.locale.languageCode == 'en' ? 'Hindi' : 'English', style: const TextStyle(fontWeight: FontWeight.bold)),
          style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildDashboard(LanguageProvider lp, List<Customer> customers, List<MilkEntry> allEntries) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + kToolbarHeight + 20,
        left: 20,
        right: 20,
        bottom: 100,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
           _buildSummaryCards(lp, customers, allEntries),
          const SizedBox(height: 32),
          _buildTodayActionCard(lp),
          const SizedBox(height: 32),
          _buildSectionTitle(lp.translate('quick actions')),
          const SizedBox(height: 16),
          _buildQuickActions(lp, customers, allEntries),
          const SizedBox(height: 32),
          _buildSectionTitle(lp.translate('customers')),
          const SizedBox(height: 16),
          _buildRecentCustomers(lp, customers, allEntries),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(LanguageProvider lp, List<Customer> customers, List<MilkEntry> allEntries) {
    double totalDailyMilk = customers.fold(0, (acc, c) => acc + c.dailyQuantity);
    
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            lp.translate('total_customers'),
            '${customers.length}',
            Icons.people_rounded,
            AppTheme.primary,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            lp.translate('daily_volume'),
            '${totalDailyMilk % 1 == 0 ? totalDailyMilk.toInt() : totalDailyMilk.toStringAsFixed(2).replaceAll(RegExp(r"0+$"), "").replaceAll(RegExp(r"\.$"), "")}L',
            Icons.water_drop_rounded,
            AppTheme.secondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: AppTheme.textPrimary,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTodayActionCard(LanguageProvider lp) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryLight, AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primary.withValues(alpha: 0.2),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lp.translate('daily_log'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            lp.translate('log_desc'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DailyEntryScreen()),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppTheme.primary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              lp.translate('confirm_delivery'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: AppTheme.textPrimary,
      ),
    );
  }

  Widget _buildQuickActions(LanguageProvider lp, List<Customer> customers, List<MilkEntry> allEntries) {
    final actions = [
      {'icon': Icons.person_add_alt_1_rounded, 'label': lp.translate('add_customer'), 'color': AppTheme.primary},
      {'icon': Icons.receipt_long_rounded, 'label': lp.translate('reports'), 'color': AppTheme.primaryLight},
      {'icon': Icons.receipt_rounded, 'label': lp.translate('company_bills'), 'color': Colors.orange},
      {'icon': Icons.settings_rounded, 'label': lp.translate('settings'), 'color': AppTheme.accent},
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: actions.map((action) => Expanded(
        child: InkWell(
          onTap: () {
            if (action['label'] == lp.translate('add_customer')) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AddCustomerScreen()));
            } else if (action['label'] == lp.translate('reports')) {
              _generateMasterReport(context, customers, allEntries);
            } else if (action['label'] == lp.translate('company_bills')) {
              setState(() => _currentIndex = 2);
            } else if (action['label'] == lp.translate('settings')) {
              _showSettingsDialog(context, lp);
            }
          },
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.subtleShadow,
                ),
                child: Icon(action['icon'] as IconData, color: action['color'] as Color),
              ),
              const SizedBox(height: 8),
              Text(
                action['label'] as String,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      )).toList(),
    );
  }

  Widget _buildRecentCustomers(LanguageProvider lp, List<Customer> customers, List<MilkEntry> allEntries) {
    if (customers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Text(lp.translate('not_logged')),
        ),
      );
    }

    return Column(
      children: customers.take(3).map((customer) {
        final customerEntries = allEntries.where((e) => e.customerId == customer.id);
        double pending = customer.previousBalance + customerEntries.fold(0.0, (acc, e) => acc + (e.quantity * e.pricePerLiter));

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppTheme.subtleShadow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => CustomerDetailScreen(customer: customer)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                      child: Text(
                        lp.translateDynamicText(customer.name).isNotEmpty ? lp.translateDynamicText(customer.name)[0].toUpperCase() : '',
                        style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lp.translateDynamicText(customer.name),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.account_balance_wallet_rounded, size: 12, color: AppTheme.textMuted),
                              const SizedBox(width: 4),
                              Text(
                                'Pending: ₹${pending.toStringAsFixed(2)}',
                                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted, size: 20),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCustomerList(LanguageProvider lp, List<Customer> customers, List<MilkEntry> allEntries) {
    final filteredCustomers = customers.where((customer) {
      final name = customer.name.toLowerCase();
      final translatedName = lp.translateDynamicText(customer.name).toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || translatedName.contains(query);
    }).toList();

    return Column(
      children: [
        SizedBox(height: MediaQuery.of(context).padding.top + kToolbarHeight + 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _buildSearchField(lp.translate('search_customer')),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 120),
            itemCount: filteredCustomers.length,
            itemBuilder: (context, index) {
              final customer = filteredCustomers[index];
              final customerEntries = allEntries.where((e) => e.customerId == customer.id);
              double pending = customer.previousBalance + customerEntries.fold(0.0, (acc, e) => acc + (e.quantity * e.pricePerLiter));

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.subtleShadow,
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => CustomerDetailScreen(customer: customer)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                            child: Text(
                              lp.translateDynamicText(customer.name).isNotEmpty ? lp.translateDynamicText(customer.name)[0].toUpperCase() : '', 
                              style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.bold, fontSize: 18)
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lp.translateDynamicText(customer.name),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textPrimary),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.account_balance_wallet_rounded, size: 14, color: AppTheme.textMuted),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Pending: ₹${pending.toStringAsFixed(2)}',
                                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, fontWeight: FontWeight.w500),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppTheme.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              '${customer.dailyQuantity}L',
                              style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.primary, fontSize: 13),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav(LanguageProvider lp) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.cardBg.withValues(alpha: 0.75),
            border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.1), width: 0.5)),
          ),
          child: BottomNavigationBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            selectedItemColor: AppTheme.primary,
            unselectedItemColor: AppTheme.textMuted,
            currentIndex: _currentIndex,
            onTap: (index) => setState(() => _currentIndex = index),
            items: [
              BottomNavigationBarItem(icon: const Icon(Icons.dashboard_rounded), label: lp.translate('dashboard')),
              BottomNavigationBarItem(icon: const Icon(Icons.people_rounded), label: lp.translate('customers')),
              BottomNavigationBarItem(icon: const Icon(Icons.business_rounded), label: lp.translate('companies')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField(String hint) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: TextField(
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  void _showSettingsDialog(BuildContext context, LanguageProvider lp) async {
    final prices = await _db.getMilkPrices();
    
    final controllers = {
      'sada': TextEditingController(text: prices['sada'].toString()),
      'pivar doodh': TextEditingController(text: prices['pivar doodh'].toString()),
      'gaay': TextEditingController(text: prices['gaay'].toString()),
      'saachi': TextEditingController(text: prices['saachi'].toString()),
    };

    if (!mounted) return;
    showDialog(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Row(
          children: [
            const Icon(Icons.settings_rounded, color: AppTheme.primary),
            const SizedBox(width: 12),
            const Text('Milk Prices', style: TextStyle(fontWeight: FontWeight.w900)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: controllers.entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextField(
                controller: e.value,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: e.key[0].toUpperCase() + e.key.substring(1),
                  prefixIcon: const Icon(Icons.currency_rupee, size: 18),
                  filled: true,
                  fillColor: AppTheme.inputBg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              ),
            )).toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final newPrices = controllers.map((key, controller) => MapEntry(key, double.tryParse(controller.text) ?? 0.0));
              
              // Detect if any price was changed
              List<Map<String, dynamic>> changedRates = [];
              for (var key in prices.keys) {
                if (prices[key] != newPrices[key] && prices[key] != null) {
                  changedRates.add({
                    'type': key,
                    'old': prices[key],
                    'new': newPrices[key],
                  });
                }
              }

              await _db.updateMilkPrices(newPrices);
              if (ctx.mounted) Navigator.pop(ctx);
              
              if (changedRates.isNotEmpty && mounted) {
                // ignore: use_build_context_synchronously
                _showBulkUpdatePrompt(context, changedRates);
              } else if (mounted) {
                // ignore: use_build_context_synchronously
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Prices updated successfully!')));
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  void _showBulkUpdatePrompt(BuildContext context, List<Map<String, dynamic>> changedRates) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Update Existing Customers?'),
        content: const Text(
          'You changed the default milk rates.\n\n'
          'Do you want to automatically update the price for ALL existing customers who are currently paying the old rates?\n\n'
          '(Note: This will only affect their future daily entries. Past entries will remain safely unchanged at the old rate.)'
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved (only for new customers).')));
            },
            child: const Text('No, Leave as is'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final messenger = ScaffoldMessenger.of(context);
              int totalUpdated = 0;
              for (var rate in changedRates) {
                if (rate['old'] != null && rate['new'] != null) {
                  int updated = await _db.bulkUpdateCustomerPrice(rate['old'], rate['new']);
                  totalUpdated += updated;
                }
              }
              if (mounted) {
                messenger.showSnackBar(SnackBar(content: Text('Bulk update complete! Updated $totalUpdated customers.')));
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, Update All'),
          ),
        ],
      ),
    );
  }

  void _generateMasterReport(BuildContext context, List<Customer> customers, List<MilkEntry> allEntries) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    
    // Calculate total outstanding per customer EXCLUDING the current ongoing month
    List<Map<String, dynamic>> customerBalances = [];
    
    for (var customer in customers) {
      final customerEntries = allEntries.where((e) => e.customerId == customer.id);
      double unpaidPastTotal = customer.previousBalance;
      
      for (var e in customerEntries) {
        // Only include past months in the outstanding report
        bool isPastMonth = e.date.year < currentMonth.year || (e.date.year == currentMonth.year && e.date.month < currentMonth.month);
        
        bool isSettled = customer.paidUntil != null && 
          (e.date.isBefore(customer.paidUntil!) || DateFormat('yyyy-MM').format(e.date) == DateFormat('yyyy-MM').format(customer.paidUntil!));
          
        if (isPastMonth && !isSettled) {
          unpaidPastTotal += (e.quantity * e.pricePerLiter);
        }
      }

      if (unpaidPastTotal > 0) {
        customerBalances.add({
          'name': customer.name,
          'phone': customer.phone,
          'amount': unpaidPastTotal,
        });
      }
    }
    
    // Sort highest debt first
    customerBalances.sort((a, b) => (b['amount'] as double).compareTo(a['amount'] as double));
    
    if (customerBalances.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All customers have cleared their past dues!')));
      }
      return;
    }
    
    Navigator.push(context, MaterialPageRoute(builder: (_) => PdfPreviewScreen(
      title: 'Master Outstanding Report',
      pdfBuilder: () => PdfService().generateMasterOutstandingReport(
        customerBalances: customerBalances,
        monthLabel: DateFormat('MMMM yyyy').format(DateTime(now.year, now.month - 1)), // Show up to previous month
      ),
    )));
  }
}
