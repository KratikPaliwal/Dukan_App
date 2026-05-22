import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter/services.dart';
import '../models/customer.dart';
import '../models/milk_entry.dart';
import '../services/database_service.dart';
import '../services/pdf_service.dart';
import 'package:intl/intl.dart';
import '../providers/language_provider.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/payment.dart';
import 'add_customer_screen.dart';
import '../theme/app_theme.dart';
import 'pdf_preview_screen.dart';

class CustomerDetailScreen extends StatefulWidget {
  final Customer customer;
  const CustomerDetailScreen({super.key, required this.customer});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  final DatabaseService _db = DatabaseService();
  final PdfService _pdf = PdfService();
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;

  @override
  Widget build(BuildContext context) {
    final lp = Provider.of<LanguageProvider>(context);
    final displayName = lp.translateDynamicText(widget.customer.name);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          surfaceTintColor: Colors.transparent,
          title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: -0.5)),
          backgroundColor: Colors.white.withValues(alpha: 0.03),
          flexibleSpace: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
              child: Container(color: Colors.transparent),
            ),
          ),
          actions: [
            IconButton(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => AddCustomerScreen(customer: widget.customer)));
              },
              icon: const Icon(Icons.edit_outlined, color: AppTheme.primary),
            ),
            IconButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                    title: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Text(
                          lp.translate('confirm_delete_title'),
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20),
                        ),
                      ],
                    ),
                    content: Text(
                      lp.translate('confirm_delete_msg'),
                      style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 15, height: 1.5),
                    ),
                    actionsPadding: const EdgeInsets.only(right: 16, bottom: 16),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(
                          lp.translate('cancel'),
                          style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          // ignore: use_build_context_synchronously
                          _db.deleteCustomer(widget.customer.id).then((_) => Navigator.pop(context));
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          lp.translate('delete'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            ),
          ],
          bottom: TabBar(
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.textMuted,
            indicatorColor: AppTheme.primary,
            tabs: [
              Tab(text: lp.translate('daily_log')),
              Tab(text: lp.translate('monthly_billing')),
              Tab(text: 'Payments'),
            ],
          ),
        ),
        body: StreamBuilder<List<MilkEntry>>(
          stream: _db.getAllEntries(widget.customer.id),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            
            final allEntries = snapshot.data!;
            
            return TabBarView(
              physics: const BouncingScrollPhysics(),
              children: [
                _buildDailyView(lp, allEntries),
                _buildMonthlyView(lp, allEntries),
                _buildPaymentView(lp),
              ],
            );
          }
        ),
      ),
    );
  }

  // ── UI Helper Methods ─────────────────────────────────────────

  Widget _buildEnhancedSummaryRow(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14, fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _buildSummaryButton({required VoidCallback onPressed, required IconData icon, required String label, required Color color}) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        foregroundColor: color,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: color.withValues(alpha: 0.2)),
        ),
      ),
    );
  }

  Widget _buildActionButton({required VoidCallback onPressed, required IconData icon, required String label, required Color color}) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  // Define helper methods to return widgets that can access the data from the stream
  Widget _buildDailyView(LanguageProvider lp, List<MilkEntry> allEntries) {
    final currentMonthEntries = allEntries.where((e) => e.date.year == _selectedYear && e.date.month == _selectedMonth).toList();
    
    double cumulativePrevBalance = widget.customer.previousBalance;
    final previousEntries = allEntries.where((e) {
      if (e.date.year < _selectedYear) return true;
      if (e.date.year == _selectedYear && e.date.month < _selectedMonth) return true;
      return false;
    });
    
    for (var e in previousEntries) {
      cumulativePrevBalance += (e.quantity * e.pricePerLiter);
    }

    final displayName = lp.translateDynamicText(widget.customer.name);
    final displayAddress = lp.translateDynamicText(widget.customer.address);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          SizedBox(height: MediaQuery.of(context).padding.top + kToolbarHeight + 60), 
          _buildProfileSection(displayName, displayAddress, lp),
          _buildBillingControls(lp),
          _buildBillingSummary(lp, currentMonthEntries, cumulativePrevBalance),
          _buildDailyList(lp, allEntries),
        ],
      ),
    );
  }

  Widget _buildMonthlyView(LanguageProvider lp, List<MilkEntry> allEntries) {
    // Group entries by month
    Map<String, List<MilkEntry>> groupedEntries = {};
    for (var entry in allEntries) {
      String key = DateFormat('yyyy-MM').format(entry.date);
      groupedEntries.putIfAbsent(key, () => []).add(entry);
    }

    // Sort months descending
    List<String> sortedMonths = groupedEntries.keys.toList()..sort((a, b) => b.compareTo(a));

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + kToolbarHeight + 60, 
        left: 20,
        right: 20,
        bottom: 20,
      ),
      itemCount: sortedMonths.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildTotalSummaryCard(lp, allEntries);
        }
        
        String monthKey = sortedMonths[index - 1];
        List<MilkEntry> monthEntries = groupedEntries[monthKey]!;
        double monthTotal = monthEntries.fold(0, (sum, e) => sum + (e.quantity * e.pricePerLiter));
        double monthQty = monthEntries.fold(0, (sum, e) => sum + e.quantity);
        DateTime monthDate = DateFormat('yyyy-MM').parse(monthKey);

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
            boxShadow: AppTheme.subtleShadow,
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.calendar_month_rounded, color: AppTheme.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('MMMM yyyy').format(monthDate),
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white),
                          ),
                          Text(
                            '${monthQty % 1 == 0 ? monthQty.toInt() : monthQty.toStringAsFixed(2).replaceAll(RegExp(r"0+$"), "").replaceAll(RegExp(r"\.$"), "")} L total milk',
                            style: TextStyle(color: Colors.grey.shade500, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    '₹${monthTotal.toStringAsFixed(0)}',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppTheme.primary, letterSpacing: -0.5),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(color: Colors.white10, height: 1),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (monthDate.year < DateTime.now().year || (monthDate.year == DateTime.now().year && monthDate.month < DateTime.now().month))
                    _buildActionButton(
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Mark Month as Paid?'),
                            content: Text('Are you sure you want to mark ${DateFormat('MMMM yyyy').format(monthDate)} as completely paid? This will securely archive all daily logs before this date.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                              ElevatedButton(
                                onPressed: () async {
                                  Navigator.pop(ctx);
                                  await _db.archiveOldRecords(widget.customer.id, monthDate);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Month settled successfully!')));
                                  }
                                },
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                child: const Text('Confirm'),
                              ),
                            ],
                          ),
                        );
                      },
                      icon: Icons.check_circle_outline_rounded,
                      color: Colors.orange,
                      label: 'Settle',
                    ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    onPressed: () {
                      double initialStartingBalance = widget.customer.previousBalance;
                      Map<String, List<MilkEntry>> allMonthlyGroups = {};
                      for (var e in allEntries) {
                        String key = DateFormat('yyyy-MM').format(e.date);
                        allMonthlyGroups.putIfAbsent(key, () => []).add(e);
                      }
                      List<Map<String, dynamic>> finalHistoricalBreakdown = [];
                      List<String> monthsToProcess = allMonthlyGroups.keys.toList()..sort();
                      for (var mKey in monthsToProcess) {
                        final mEntries = allMonthlyGroups[mKey]!;
                        final mDate = mEntries.first.date;
                        bool isPreviewMonthOrBefore = mDate.year < monthDate.year || (mDate.year == monthDate.year && mDate.month <= monthDate.month);
                        if (isPreviewMonthOrBefore) {
                          finalHistoricalBreakdown.add({
                            'month': DateFormat('MMMM yyyy').format(mDate),
                            'qty': mEntries.fold(0.0, (sum, e) => sum + e.quantity),
                            'total': mEntries.fold(0.0, (sum, e) => sum + (e.quantity * e.pricePerLiter)),
                          });
                        }
                      }
                      Navigator.push(context, MaterialPageRoute(builder: (_) => PdfPreviewScreen(
                        title: 'Bill Preview',
                        pdfBuilder: () => _pdf.generateMonthlyBill(
                          customer: widget.customer,
                          monthEntries: monthEntries,
                          previousBalance: initialStartingBalance,
                          monthLabel: DateFormat('MMMM yyyy').format(monthDate),
                          translations: {},
                          historicalBreakdown: finalHistoricalBreakdown,
                        ),
                      )));
                    },
                    icon: Icons.visibility_outlined,
                    color: AppTheme.primary,
                    label: 'Preview',
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    onPressed: () async {
                      double initialStartingBalance = widget.customer.previousBalance;
                      Map<String, List<MilkEntry>> allMonthlyGroups = {};
                      for (var e in allEntries) {
                        String key = DateFormat('yyyy-MM').format(e.date);
                        allMonthlyGroups.putIfAbsent(key, () => []).add(e);
                      }
                      List<Map<String, dynamic>> finalHistoricalBreakdown = [];
                      List<String> monthsToProcess = allMonthlyGroups.keys.toList()..sort();
                      for (var mKey in monthsToProcess) {
                        final mEntries = allMonthlyGroups[mKey]!;
                        final mDate = mEntries.first.date;
                        bool isPreviewMonthOrBefore = mDate.year < monthDate.year || (mDate.year == monthDate.year && mDate.month <= monthDate.month);
                        if (isPreviewMonthOrBefore) {
                          finalHistoricalBreakdown.add({
                            'month': DateFormat('MMMM yyyy').format(mDate),
                            'qty': mEntries.fold(0.0, (sum, e) => sum + e.quantity),
                            'total': mEntries.fold(0.0, (sum, e) => sum + (e.quantity * e.pricePerLiter)),
                          });
                        }
                      }
                      final bytes = await _pdf.generateMonthlyBill(
                        customer: widget.customer,
                        monthEntries: monthEntries,
                        previousBalance: initialStartingBalance,
                        monthLabel: DateFormat('MMMM yyyy').format(monthDate),
                        translations: {},
                        historicalBreakdown: finalHistoricalBreakdown,
                      );
                      await _pdf.shareToWhatsApp(bytes, 'Bill_${widget.customer.name}_${DateFormat('MMM').format(monthDate)}.pdf', widget.customer.phone);
                    },
                    icon: Icons.share_rounded,
                    color: Colors.green,
                    label: 'Share',
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );

  }

  Widget _buildTotalSummaryCard(LanguageProvider lp, List<MilkEntry> allEntries) {
    final now = DateTime.now();
    final billMonth = DateTime(now.year, now.month);
    
    // Group ALL entries strictly
    double initialStartingBalance = widget.customer.previousBalance;
    Map<String, List<MilkEntry>> allMonthlyGroups = {};
    for (var e in allEntries) {
      String key = DateFormat('yyyy-MM').format(e.date);
      allMonthlyGroups.putIfAbsent(key, () => []).add(e);
    }

    List<Map<String, dynamic>> finalHistoricalBreakdown = [];
    List<String> monthsToProcess = allMonthlyGroups.keys.toList()..sort();

    for (var mKey in monthsToProcess) {
      final mEntries = allMonthlyGroups[mKey]!;
      final mDate = mEntries.first.date;
      
      // Exclude current ongoing month from the historical breakdown for the main preview
      bool isPastMonth = mDate.year < billMonth.year || (mDate.year == billMonth.year && mDate.month < billMonth.month);
      if (isPastMonth) {
        finalHistoricalBreakdown.add({
          'month': DateFormat('MMMM yyyy').format(mDate),
          'qty': mEntries.fold(0.0, (sum, e) => sum + e.quantity),
          'total': mEntries.fold(0.0, (sum, e) => sum + (e.quantity * e.pricePerLiter)),
        });
      }
    }

    double billMonthTotal = (allMonthlyGroups[DateFormat('yyyy-MM').format(billMonth)] ?? []).fold(0.0, (sum, e) => sum + (e.quantity * e.pricePerLiter));
    double grandTotal = initialStartingBalance + finalHistoricalBreakdown.fold(0.0, (sum, item) => sum + (item['total'] as double)) + billMonthTotal;

    return Container(
      margin: const EdgeInsets.only(bottom: 32),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 25,
            offset: const Offset(0, 15),
          ),
        ],
        border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Financial Summary',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
              Icon(Icons.analytics_outlined, color: Colors.white.withValues(alpha: 0.4), size: 20),
            ],
          ),
          const SizedBox(height: 20),
          _buildEnhancedSummaryRow(
            'Starting Balance', 
            '₹${initialStartingBalance.toStringAsFixed(0)}', 
            Icons.account_balance_wallet_outlined,
            Colors.white70
          ),
          if (finalHistoricalBreakdown.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildEnhancedSummaryRow(
              'Unpaid History', 
              '₹${finalHistoricalBreakdown.fold(0.0, (sum, item) => sum + (item['total'] as double)).toStringAsFixed(0)}', 
              Icons.history_rounded,
              Colors.orange.shade300
            ),
          ],
          const SizedBox(height: 12),
          _buildEnhancedSummaryRow(
            'Current Month Bill', 
            '₹${billMonthTotal.toStringAsFixed(0)}', 
            Icons.receipt_outlined,
            Colors.white70
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Divider(color: Colors.white10, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lp.translate('payment_due'),
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${grandTotal.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
                ),
                child: const Text('OVERDUE', style: TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildSummaryButton(
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => PdfPreviewScreen(
                      title: 'Statement Preview',
                      pdfBuilder: () => _pdf.generateMonthlyBill(
                        customer: widget.customer,
                        monthEntries: [], 
                        previousBalance: initialStartingBalance,
                        monthLabel: DateFormat('MMM yyyy').format(DateTime(now.year, now.month - 1)),
                        translations: {},
                        historicalBreakdown: finalHistoricalBreakdown,
                      ),
                    )));
                  },
                  icon: Icons.remove_red_eye_outlined,
                  label: 'Preview',
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryButton(
                  onPressed: () async {
                    final bytes = await _pdf.generateMonthlyBill(
                      customer: widget.customer,
                      monthEntries: [], 
                      previousBalance: initialStartingBalance,
                      monthLabel: DateFormat('MMM yyyy').format(DateTime(now.year, now.month - 1)),
                      translations: {},
                      historicalBreakdown: finalHistoricalBreakdown,
                    );
                    await _pdf.shareToWhatsApp(bytes, 'Outstanding_Bill_${widget.customer.name}.pdf', widget.customer.phone);
                  },
                  icon: Icons.share_rounded,
                  label: 'WhatsApp',
                  color: Colors.green.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _showRecordPaymentDialog(context, grandTotal),
              icon: const Icon(Icons.payments_rounded, size: 20),
              label: const Text('Record Payment'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF0F172A),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
        ],
      ),
    );

  }

  void _showRecordPaymentDialog(BuildContext context, double totalDue) {
    final TextEditingController amountController = TextEditingController();
    final FocusNode focusNode = FocusNode();
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        Future.delayed(const Duration(milliseconds: 400), () {
          if (ctx.mounted) {
            focusNode.requestFocus();
            SystemChannels.textInput.invokeMethod('TextInput.show');
          }
        });

        return Container(
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: AppTheme.primary.withValues(alpha: 0.3), width: 1.5)),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            left: 24,
            right: 24,
            top: 12,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.textMuted.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.payments_rounded, color: AppTheme.primary, size: 22),
                        SizedBox(width: 10),
                        Text('Record Payment', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: AppTheme.textPrimary)),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(ctx),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceDark,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.close_rounded, color: AppTheme.textMuted, size: 18),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Amount input — placed at the top for prominence
                const Text('Amount Received', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textSecondary)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: amountController,
                  focusNode: focusNode,
                  autofocus: true,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppTheme.textPrimary, letterSpacing: -0.5),
                  onTap: () {
                    SystemChannels.textInput.invokeMethod('TextInput.show');
                  },
                  decoration: InputDecoration(
                    hintText: '0',
                    hintStyle: TextStyle(color: AppTheme.textMuted.withValues(alpha: 0.4), fontSize: 28, fontWeight: FontWeight.w900),
                    prefixIcon: Container(
                      padding: const EdgeInsets.all(12),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.currency_rupee, color: AppTheme.primary, size: 18),
                      ),
                    ),
                    filled: true,
                    fillColor: AppTheme.surfaceDark,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: AppTheme.primary.withValues(alpha: 0.5), width: 1.5),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) return 'Enter an amount';
                    final parsed = double.tryParse(val.trim());
                    if (parsed == null || parsed <= 0) return 'Enter a valid amount';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                // Total due info
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.primary.withValues(alpha: 0.15)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.account_balance_wallet_rounded, color: AppTheme.primary.withValues(alpha: 0.7), size: 20),
                      const SizedBox(width: 12),
                      const Text('Total Due', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w600, fontSize: 14)),
                      const Spacer(),
                      Text('₹ ${totalDue.toStringAsFixed(2)}', style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w900, fontSize: 16)),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      final amount = double.parse(amountController.text.trim());
                      Navigator.pop(ctx);
                      _showConfirmPaymentDialog(amount, totalDue);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 54),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('Next Step', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showConfirmPaymentDialog(double amount, double totalDue) {
    if (!mounted) return;
    final remaining = totalDue - amount;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 48),
            ),
            const SizedBox(height: 20),
            const Text('Confirm Payment', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: AppTheme.textPrimary)),
            const SizedBox(height: 16),
            Text(
              '₹ ${amount.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.green, letterSpacing: -1),
            ),
            const SizedBox(height: 6),
            Text(
              'received from ${widget.customer.name.split(' ').first}',
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),
            if (remaining > 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.15)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.info_outline_rounded, color: Colors.red.shade300, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'Remaining: ₹ ${remaining.toStringAsFixed(2)}',
                      style: TextStyle(color: Colors.red.shade300, fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ],
                ),
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.withValues(alpha: 0.15)),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle_rounded, color: Colors.green, size: 16),
                    SizedBox(width: 8),
                    Text(
                      'Bill fully cleared! ✓',
                      style: TextStyle(color: Colors.green, fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textMuted,
                    side: BorderSide(color: AppTheme.textMuted.withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Go Back', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    final navigator = Navigator.of(ctx);
                    navigator.pop(); // Close the dialog first
                    
                    await _db.recordPayment(widget.customer.id, amount);
                    
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('✓ ₹ ${amount.toStringAsFixed(2)} payment recorded!'),
                          backgroundColor: Colors.green.shade700,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Confirm', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  Widget _buildProfileSection(String displayName, String displayAddress, LanguageProvider lp) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 0.5),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 35,
                backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                child: Text(
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : '',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: AppTheme.primary),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayName, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                    const SizedBox(height: 2),
                    Text(widget.customer.phone, style: TextStyle(color: Colors.grey.shade400, fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => _launchCaller(widget.customer.phone),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.call, size: 12, color: AppTheme.primary),
                            SizedBox(width: 6),
                            Text('Call Customer', style: TextStyle(color: AppTheme.primary, fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (widget.customer.paidUntil != null) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded, color: Colors.green, size: 18),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Account settled up to ${DateFormat('MMMM yyyy').format(widget.customer.paidUntil!)}',
                      style: const TextStyle(color: Colors.green, fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _buildCompactInfo('Daily Supply', '${widget.customer.dailyQuantity}L', Icons.water_drop_outlined)),
              const SizedBox(width: 16),
              Expanded(child: _buildCompactInfo('Milk Price', '₹${widget.customer.pricePerLiter}', Icons.payments_outlined)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactInfo(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.primary, size: 16),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: Colors.white)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBillingControls(LanguageProvider lp) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(lp.translate('monthly_billing'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Builder(
                    builder: (context) {
                      int historyMonths = ((DateTime.now().year - widget.customer.createdAt.year) * 12 + 
                                            DateTime.now().month - widget.customer.createdAt.month + 1).clamp(1, 120);
                                            
                      final now = DateTime.now();
                      final availableDates = List.generate(historyMonths, (i) => DateTime(now.year, now.month - i));
                      
                      DateTime currentValue = DateTime(_selectedYear, _selectedMonth);
                      if (!availableDates.contains(currentValue)) {
                        currentValue = availableDates.first;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) {
                            setState(() { _selectedYear = currentValue.year; _selectedMonth = currentValue.month; });
                          }
                        });
                      }

                      return DropdownButton<DateTime>(
                        value: currentValue,
                        underline: const SizedBox(),
                        isExpanded: true,
                        items: availableDates.map((date) {
                          return DropdownMenuItem(
                            value: date,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text(DateFormat('MMM yyyy').format(date), style: const TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedMonth = val.month;
                              _selectedYear = val.year;
                            });
                          }
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime(2023, _selectedMonth, 1),
                lastDate: DateTime.now(),
              );
              if (picked != null && mounted) {
                // ignore: use_build_context_synchronously
                _showEditDialog(context, MilkEntry(
                  id: '',
                  customerId: widget.customer.id,
                  date: picked,
                  quantity: widget.customer.dailyQuantity,
                  pricePerLiter: widget.customer.pricePerLiter,
                  status: 'delivered',
                ), lp);
              }
            },
            icon: const Icon(Icons.history_edu, size: 18),
            label: Text(lp.translate('log_missed')),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primary,
              side: const BorderSide(color: AppTheme.primary),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillingSummary(LanguageProvider lp, List<MilkEntry> currentMonthEntries, double cumulativePrevBalance) {
    double currentMonthTotal = currentMonthEntries.fold(0, (sum, entry) => sum + (entry.quantity * entry.pricePerLiter));
    double totalAmount = currentMonthTotal + cumulativePrevBalance;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05), width: 1),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildModernSummaryItem('This Month', '₹${currentMonthTotal.toStringAsFixed(0)}', AppTheme.primary),
              _buildModernSummaryItem('Previous', '₹${cumulativePrevBalance.toStringAsFixed(0)}', Colors.grey.shade400),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Divider(color: Colors.white10, height: 1),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lp.translate('payment_due'),
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₹${totalAmount.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -0.5),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.primary, size: 16),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModernSummaryItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.grey.shade500, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800)),
      ],
    );
  }

  Widget _buildDailyList(LanguageProvider lp, List<MilkEntry> entries) {
    entries.sort((a, b) => b.date.compareTo(a.date)); // Newest first

    if (entries.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(40.0),
        child: Text(lp.translate('record_not_found')),
      );
    }

    return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          itemCount: entries.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final entry = entries[index];
            final bool isAbsent = entry.status == 'not_delivered';

            return InkWell(
              onTap: () => _showEditDialog(context, entry, lp),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(DateFormat('EEE, MMM d').format(entry.date), style: const TextStyle(fontWeight: FontWeight.bold)),
                        if (isAbsent) Text(lp.translate('absent'), style: const TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Row(
                      children: [
                        Text('${entry.quantity}L', style: TextStyle(fontWeight: FontWeight.bold, color: isAbsent ? AppTheme.textMuted : AppTheme.primary)),
                        const SizedBox(width: 24),
                        Text('₹${(entry.quantity * entry.pricePerLiter).toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
  }

  void _showEditDialog(BuildContext context, MilkEntry entry, LanguageProvider lp) {
    double currentQty = entry.quantity;
    bool isAbsent = entry.status == 'not_delivered';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit ${DateFormat('MMM d').format(entry.date)}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () => setDialogState(() => currentQty = (currentQty - 0.25).clamp(0, 50)),
                    icon: const Icon(Icons.remove),
                  ),
                  Text('${currentQty.toStringAsFixed(2)} L', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  IconButton(
                    onPressed: () => setDialogState(() => currentQty = (currentQty + 0.25).clamp(0, 50)),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: Text(lp.translate('absent')),
                value: isAbsent,
                activeThumbColor: Colors.red,
                onChanged: (val) {
                  setDialogState(() {
                    isAbsent = val;
                    if (isAbsent) { currentQty = 0; }
                    else if (currentQty == 0) { currentQty = widget.customer.dailyQuantity; }
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(lp.translate('cancel'))),
            ElevatedButton(
              onPressed: () async {
                final updated = MilkEntry(
                  id: entry.id,
                  customerId: entry.customerId,
                  date: entry.date,
                  quantity: isAbsent ? 0 : currentQty,
                  pricePerLiter: entry.pricePerLiter,
                  status: isAbsent ? 'not_delivered' : 'delivered',
                );
                await _db.addMilkEntry(updated);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentView(LanguageProvider lp) {
    return StreamBuilder<List<Payment>>(
      stream: _db.getPayments(widget.customer.id),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final payments = snapshot.data!;
        // Sort in memory to avoid needing a Firestore composite index
        payments.sort((a, b) => b.date.compareTo(a.date));
        
        if (payments.isEmpty) {
          return Padding(
            padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top + kToolbarHeight + 60),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(color: AppTheme.cardBg, shape: BoxShape.circle),
                    child: Icon(Icons.payments_outlined, size: 48, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 16),
                  Text('No payment records', style: TextStyle(color: Colors.grey.shade500, fontSize: 16, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          );
        }

        final totalReceived = payments.fold(0.0, (sum, p) => sum + p.amount);

        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + kToolbarHeight + 60,
            left: 20,
            right: 20,
            bottom: 32,
          ),
          itemCount: payments.length + 1,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return Container(
                margin: const EdgeInsets.only(bottom: 20),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF065F46), Color(0xFF059669)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(color: Colors.green.withValues(alpha: 0.2), blurRadius: 15, offset: const Offset(0, 8)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('COLLECTION SUMMARY', style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontWeight: FontWeight.w900, fontSize: 10, letterSpacing: 1.5)),
                        const Icon(Icons.account_balance_rounded, color: Colors.white30, size: 20),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('₹${totalReceived.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 36, letterSpacing: -1)),
                    const SizedBox(height: 4),
                    Text('Total amount collected to date', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12, fontWeight: FontWeight.w500)),
                  ],
                ),
              );
            }

            final p = payments[index - 1];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.1), 
                      borderRadius: BorderRadius.circular(12)
                    ),
                    child: const Icon(Icons.receipt_long_outlined, color: Colors.green, size: 20),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(DateFormat('MMM dd, yyyy').format(p.date), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16)),
                        Text(DateFormat('hh:mm a').format(p.date), style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₹${p.amount.toInt()}',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.white),
                      ),
                      const Text('RECEIVED', style: TextStyle(color: Colors.green, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _launchCaller(String phone) async {
    final Uri url = Uri.parse('tel:$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not launch dialer')));
    }
  }

}
