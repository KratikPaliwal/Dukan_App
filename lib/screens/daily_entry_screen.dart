import 'package:flutter/material.dart';
import 'dart:ui';
import '../models/customer.dart';
import '../models/milk_entry.dart';
import '../services/database_service.dart';
import 'package:intl/intl.dart';
import '../providers/language_provider.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';

class DailyEntryScreen extends StatefulWidget {
  const DailyEntryScreen({super.key});

  @override
  State<DailyEntryScreen> createState() => _DailyEntryScreenState();
}

class _DailyEntryScreenState extends State<DailyEntryScreen> {
  final DatabaseService _db = DatabaseService();
  DateTime _selectedDate = DateTime.now();
  Map<String, double> _overriddenQuantities = {};
  Map<String, double> _overriddenPrices = {};
  Map<String, bool> _absentStatus = {};
  bool _isSaving = false;
  bool _isLoadingEntries = false;

  @override
  void initState() {
    super.initState();
    _loadEntriesForDate();
  }

  Future<void> _loadEntriesForDate() async {
    setState(() => _isLoadingEntries = true);
    try {
      final entries = await _db.getDailyEntries(_selectedDate).first;
      final Map<String, double> newQtys = {};
      final Map<String, double> newPrices = {};
      final Map<String, bool> newAbsents = {};
      
      for (var entry in entries) {
        newQtys[entry.customerId] = entry.quantity;
        newPrices[entry.customerId] = entry.pricePerLiter;
        newAbsents[entry.customerId] = entry.status == 'not_delivered';
      }
      
      setState(() {
        _overriddenQuantities = newQtys;
        _overriddenPrices = newPrices;
        _absentStatus = newAbsents;
      });
    } catch (e) {
      debugPrint('Error loading entries: $e');
    } finally {
      setState(() => _isLoadingEntries = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lp = Provider.of<LanguageProvider>(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppTheme.scaffoldBg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lp.translate('daily_log'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(DateFormat('EEEE, MMM d, yyyy').format(_selectedDate), style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
          ],
        ),
        backgroundColor: AppTheme.cardBg.withValues(alpha: 0.75),
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
            child: Container(color: Colors.transparent),
          ),
        ),
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (picked != null) {
                setState(() {
                  _selectedDate = picked;
                  _overriddenQuantities.clear();
                  _overriddenPrices.clear();
                  _absentStatus.clear();
                });
                _loadEntriesForDate();
              }
            },
            icon: const Icon(Icons.calendar_month, color: AppTheme.primary),
          ),
        ],
      ),
      body: _isLoadingEntries 
        ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
        : StreamBuilder<List<Customer>>(
            stream: _db.getCustomers(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.primary));
              final customers = snapshot.data!;
              if (customers.isEmpty) return const Center(child: Text('Add customers to start logging.'));

              return ListView.builder(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + kToolbarHeight + 20,
                  left: 16,
                  right: 16,
                  bottom: 120, // padding for the bottom bar
                ),
                itemCount: customers.length,
                itemBuilder: (context, index) {
                  final customer = customers[index];
                  final isAbsent = _absentStatus[customer.id] ?? false;
                  
                  // Check if we have a loaded entry for this customer
                  final bool isAlreadyLogged = _overriddenQuantities.containsKey(customer.id);
                  final currentQty = _overriddenQuantities[customer.id] ?? customer.dailyQuantity;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: isAbsent ? AppTheme.inputBg : AppTheme.cardBg,
                      border: isAlreadyLogged ? Border.all(color: AppTheme.primary.withValues(alpha: 0.2), width: 1) : null,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppTheme.subtleShadow,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: isAbsent ? AppTheme.inputBg : AppTheme.primary.withValues(alpha: 0.1),
                            child: Text(
                              lp.translateDynamicText(customer.name).isNotEmpty ? lp.translateDynamicText(customer.name)[0].toUpperCase() : '',
                              style: TextStyle(
                                color: isAbsent ? AppTheme.textMuted : AppTheme.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        lp.translateDynamicText(customer.name),
                                        style: TextStyle(fontWeight: FontWeight.bold, color: isAbsent ? AppTheme.textMuted : AppTheme.textPrimary),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isAlreadyLogged) ...[
                                      const SizedBox(width: 8),
                                      const Icon(Icons.check_circle, color: AppTheme.primary, size: 14),
                                    ]
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppTheme.scaffoldBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text('Daily: ${customer.dailyQuantity}L', style: const TextStyle(fontSize: 10, color: AppTheme.textMuted, fontWeight: FontWeight.bold)),
                                    ),
                                    GestureDetector(
                                      onTap: () => _showPriceEditDialog(context, customer),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: (_overriddenPrices[customer.id] != null && _overriddenPrices[customer.id] != customer.pricePerLiter) 
                                              ? AppTheme.warningLight 
                                              : AppTheme.scaffoldBg,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '₹${(_overriddenPrices[customer.id] ?? customer.pricePerLiter).toStringAsFixed(2)}/L', 
                                          style: TextStyle(
                                            fontSize: 10, 
                                            fontWeight: FontWeight.bold, 
                                            color: (_overriddenPrices[customer.id] != null && _overriddenPrices[customer.id] != customer.pricePerLiter) 
                                                ? AppTheme.warning 
                                                : AppTheme.textSecondary
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildQuantityControls(lp, customer, isAbsent, currentQty),
                          const SizedBox(width: 16),
                          IconButton(
                            onPressed: () => setState(() {
                              _absentStatus[customer.id] = !isAbsent;
                              // If we are overriding, make sure this stays in the "logged" set
                              if (!_overriddenQuantities.containsKey(customer.id)) {
                                _overriddenQuantities[customer.id] = isAbsent ? customer.dailyQuantity : 0;
                              }
                            }),
                            icon: Icon(
                              isAbsent ? Icons.cancel_outlined : Icons.check_circle,
                              color: isAbsent ? AppTheme.textMuted : AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
      bottomNavigationBar: _buildSaveButton(lp),
    );
  }

  void _showPriceEditDialog(BuildContext context, Customer customer) {
    final controller = TextEditingController(text: (_overriddenPrices[customer.id] ?? customer.pricePerLiter).toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit Price for ${customer.name}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Price per Liter (Rs.)',
            suffixText: '/ L',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _overriddenPrices[customer.id] = double.tryParse(controller.text) ?? customer.pricePerLiter;
              });
              Navigator.pop(ctx);
            },
            child: const Text('Save Rate'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuantityControls(LanguageProvider lp, Customer customer, bool isAbsent, double currentQty) {
    if (isAbsent) return Text(lp.translate('absent').toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.textMuted));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => setState(() => _overriddenQuantities[customer.id] = (currentQty - 0.25).clamp(0, 50)),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: AppTheme.scaffoldBg, borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.remove, size: 16, color: AppTheme.textPrimary),
          ),
        ),
        SizedBox(
          width: 46,
          child: Text('${currentQty.toStringAsFixed(2)}L', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppTheme.primary)),
        ),
        InkWell(
          onTap: () => setState(() => _overriddenQuantities[customer.id] = (currentQty + 0.25).clamp(0, 50)),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: AppTheme.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.add, size: 16, color: AppTheme.primary),
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton(LanguageProvider lp) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: ElevatedButton(
        onPressed: _isSaving ? null : _saveAllEntries,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _isSaving 
          ? const CircularProgressIndicator(color: Colors.white)
          : Text(lp.translate('confirm_delivery'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }

  Future<void> _saveAllEntries() async {
    setState(() => _isSaving = true);
    try {
      final customersSnapshot = await _db.getCustomers().first;
      for (final customer in customersSnapshot) {
        final isAbsent = _absentStatus[customer.id] ?? false;
        final qty = isAbsent ? 0.0 : (_overriddenQuantities[customer.id] ?? customer.dailyQuantity);
        final price = _overriddenPrices[customer.id] ?? customer.pricePerLiter;
        
        final entry = MilkEntry(
          id: '',
          customerId: customer.id,
          date: _selectedDate,
          quantity: qty,
          pricePerLiter: price,
          status: isAbsent ? 'not_delivered' : 'delivered',
        );
        await _db.addMilkEntry(entry);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }
}
