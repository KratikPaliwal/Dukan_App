import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/company.dart';
import '../models/company_bill.dart';
import '../services/database_service.dart';
import '../providers/language_provider.dart';
import '../theme/app_theme.dart';
import 'dart:convert';
import 'dart:ui';

class CompanyBillsScreen extends StatefulWidget {
  final Company company;

  const CompanyBillsScreen({super.key, required this.company});

  @override
  State<CompanyBillsScreen> createState() => _CompanyBillsScreenState();
}

enum BillFilter { all, thisWeek, thisMonth, unpaid }

class _CompanyBillsScreenState extends State<CompanyBillsScreen> {
  final DatabaseService _db = DatabaseService();
  final ImagePicker _picker = ImagePicker();
  BillFilter _selectedFilter = BillFilter.all;

  @override
  Widget build(BuildContext context) {
    final lp = Provider.of<LanguageProvider>(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppTheme.scaffoldBg,
      appBar: AppBar(
        backgroundColor: AppTheme.cardBg.withValues(alpha: 0.75),
        elevation: 0,
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
            child: Container(color: Colors.transparent),
          ),
        ),
        title: Text(
          widget.company.name,
          style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
        ),
        iconTheme: const IconThemeData(color: AppTheme.primary),
      ),
      body: StreamBuilder<List<CompanyBill>>(
        stream: _db.getCompanyBills(widget.company.name),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          final bills = snapshot.data ?? [];
          final now = DateTime.now();
          final filteredBills = bills.where((b) {
            if (_selectedFilter == BillFilter.thisWeek) {
               return now.difference(b.date).inDays <= 7;
            } else if (_selectedFilter == BillFilter.thisMonth) {
               return b.date.year == now.year && b.date.month == now.month;
            } else if (_selectedFilter == BillFilter.unpaid) {
               return !b.isPaid;
            }
            return true;
          }).toList();

          final double totalPending = bills.where((b) => !b.isPaid).fold(0.0, (sum, b) => sum + b.amount);

          return Column(
            children: [
              const SizedBox(height: kToolbarHeight + 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildSummaryCard(lp, totalPending),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildFilterChips(lp),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: filteredBills.isEmpty 
                  ? _buildEmptyState(lp)
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      itemCount: filteredBills.length,
                      itemBuilder: (context, index) => _buildBillCard(context, lp, filteredBills[index]),
                    ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddBillDialog(context, lp),
        icon: const Icon(Icons.add_photo_alternate_rounded),
        label: Text(lp.translate('add_bill')),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
    );
  }

  String _getFilterName(BillFilter filter, LanguageProvider lp) {
    switch (filter) {
      case BillFilter.all: return lp.translate('all');
      case BillFilter.thisWeek: return lp.translate('this_week');
      case BillFilter.thisMonth: return lp.translate('this_month');
      case BillFilter.unpaid: return lp.translate('unpaid');
    }
  }

  Widget _buildSummaryCard(LanguageProvider lp, double totalPending) {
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
            color: AppTheme.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lp.translate('amount_due'),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '₹${totalPending.toStringAsFixed(2)}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChips(LanguageProvider lp) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: BillFilter.values.map((filter) {
          final isSelected = _selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ChoiceChip(
              label: Text(_getFilterName(filter, lp)),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) setState(() => _selectedFilter = filter);
              },
              selectedColor: AppTheme.primary,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textPrimary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              backgroundColor: AppTheme.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState(LanguageProvider lp) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.receipt_long_outlined, size: 80, color: AppTheme.textMuted.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            lp.translate('record_not_found'),
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildBillCard(BuildContext context, LanguageProvider lp, CompanyBill bill) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _showBillDetails(context, lp, bill),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: bill.imageUrl != null 
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: bill.imageUrl!.startsWith('data:image')
                            ? Image.memory(base64Decode(bill.imageUrl!.split(',').last), fit: BoxFit.cover)
                            : Image.network(bill.imageUrl!, fit: BoxFit.cover),
                        )
                      : const Icon(Icons.image_not_supported_rounded, color: AppTheme.primary),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bill.companyName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        Text(
                          DateFormat('dd MMM yyyy').format(bill.date),
                          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₹${bill.amount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.primary),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: bill.isPaid 
                            ? Colors.green.withValues(alpha: 0.1) 
                            : Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          lp.translate(bill.isPaid ? 'paid' : 'unpaid'),
                          style: TextStyle(
                            color: bill.isPaid ? Colors.green : Colors.orange,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAddCompanyDialog(BuildContext context, LanguageProvider lp) {
    // Left empty or handled elsewhere
  }

  Future<ImageSource?> _showImageSourceActionSheet(BuildContext context, LanguageProvider lp) {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.textMuted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              lp.translate('select_image_source'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildSourceOption(
                  icon: Icons.camera_alt_rounded,
                  label: lp.translate('camera'),
                  onTap: () => Navigator.pop(ctx, ImageSource.camera),
                ),
                _buildSourceOption(
                  icon: Icons.photo_library_rounded,
                  label: lp.translate('gallery'),
                  onTap: () => Navigator.pop(ctx, ImageSource.gallery),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceOption({required IconData icon, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 120,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceDark,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.divider, width: 0.5),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.primary, size: 32),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textPrimary),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddBillDialog(BuildContext context, LanguageProvider lp) {
    final amountController = TextEditingController();
    File? selectedImage;
    DateTime selectedDate = DateTime.now();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: const BoxDecoration(
            color: AppTheme.scaffoldBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
          ),
          padding: EdgeInsets.only(
            top: 32,
            left: 24,
            right: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 32,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lp.translate('add_bill'), style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                TextField(
                  controller: amountController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: lp.translate('bill_amount'),
                    prefixIcon: const Icon(Icons.currency_rupee, size: 18),
                    filled: true,
                    fillColor: AppTheme.inputBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (pickedDate != null) setModalState(() => selectedDate = pickedDate);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.inputBg,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 18, color: AppTheme.primary),
                        const SizedBox(width: 12),
                        Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () async {
                    final source = await _showImageSourceActionSheet(context, lp);
                    if (source == null) return;
                    
                    final picked = await _picker.pickImage(
                      source: source,
                      maxWidth: 800,
                      maxHeight: 800,
                      imageQuality: 70,
                    );
                    if (picked != null) setModalState(() => selectedImage = File(picked.path));
                  },
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppTheme.inputBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.primary.withValues(alpha: 0.2)),
                    ),
                    child: selectedImage != null 
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(selectedImage!, fit: BoxFit.cover),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.add_a_photo_rounded, color: AppTheme.primary, size: 40),
                            const SizedBox(height: 8),
                            Text(lp.translate('select_image'), style: const TextStyle(color: AppTheme.textMuted)),
                          ],
                        ),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (amountController.text.isEmpty) return;
                      
                      final navigator = Navigator.of(context);
                      
                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (_) => const Center(child: CircularProgressIndicator()),
                      );
                      
                      try {
                        String? imageUrl;
                        if (selectedImage != null) {
                          imageUrl = await _db.uploadBillImage(selectedImage!);
                        }

                        final bill = CompanyBill(
                          id: '',
                          companyName: widget.company.name,
                          amount: double.tryParse(amountController.text) ?? 0.0,
                          date: selectedDate,
                          imageUrl: imageUrl,
                          isPaid: false,
                        );

                        await _db.addCompanyBill(bill);
                        if (context.mounted) {
                          navigator.pop(); // Pop loading
                          navigator.pop(); // Pop sheet
                        }
                      } catch (e) {
                        if (context.mounted) {
                          navigator.pop(); // Pop loading
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(lp.translate('save'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showBillDetails(BuildContext context, LanguageProvider lp, CompanyBill bill) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: AppTheme.scaffoldBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(bill.companyName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                      Text(DateFormat('dd MMMM yyyy').format(bill.date), style: const TextStyle(color: AppTheme.textSecondary)),
                    ],
                  ),
                  Text(
                    '₹${bill.amount.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.primary),
                  ),
                ],
              ),
            ),
            Expanded(
              child: bill.imageUrl != null 
                ? InteractiveViewer(
                    child: bill.imageUrl!.startsWith('data:image')
                      ? Image.memory(base64Decode(bill.imageUrl!.split(',').last), fit: BoxFit.contain)
                      : Image.network(
                          bill.imageUrl!,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(child: CircularProgressIndicator());
                          },
                        ),
                  )
                : const Center(child: Text('No Image Available')),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await _db.updateCompanyBill(bill.copyWith(isPaid: !bill.isPaid));
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      icon: Icon(bill.isPaid ? Icons.close : Icons.check),
                      label: Text(lp.translate(bill.isPaid ? 'mark_unpaid' : 'mark_paid')),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  IconButton(
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Delete Bill?'),
                          content: const Text('Are you sure you want to delete this bill record?'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await _db.deleteCompanyBill(bill.id);
                        if (ctx.mounted) Navigator.pop(ctx);
                      }
                    },
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.red.withValues(alpha: 0.1),
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
