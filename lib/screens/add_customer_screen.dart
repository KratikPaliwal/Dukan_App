import 'package:flutter/material.dart';
import 'dart:ui';
import '../models/customer.dart';
import '../services/database_service.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../theme/app_theme.dart';

class AddCustomerScreen extends StatefulWidget {
  final Customer? customer;
  const AddCustomerScreen({super.key, this.customer});

  @override
  State<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends State<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _db = DatabaseService();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _quantityController;
  late final TextEditingController _balanceController;

  bool _isLoading = false;
  Map<String, double> _milkPrices = {};
  String? _selectedMilkType;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.customer?.name ?? '');
    _phoneController = TextEditingController(text: widget.customer?.phone ?? '');
    _addressController = TextEditingController(text: widget.customer?.address ?? '');
    _quantityController = TextEditingController(text: widget.customer?.dailyQuantity.toString() ?? '');
    _balanceController = TextEditingController(text: widget.customer != null ? widget.customer!.previousBalance.toString() : '');
    
    // Pre-select milk type when editing an existing customer
    if (widget.customer != null && widget.customer!.milkType.isNotEmpty) {
      _selectedMilkType = widget.customer!.milkType;
    }
    
    _loadPrices();
  }

  Future<void> _loadPrices() async {
    try {
      final prices = await _db.getMilkPrices();
      if (mounted) {
        setState(() {
          _milkPrices = prices;
        });
      }
    } catch (e) {
      debugPrint('Error loading milk prices: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error loading milk types: $e')));
      }
    }
  }

  double get _currentPrice {
    if (_selectedMilkType != null && _milkPrices.containsKey(_selectedMilkType)) {
      return _milkPrices[_selectedMilkType]!;
    }
    return 0.0;
  }

  Future<void> _saveCustomer() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedMilkType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a milk type')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    try {
      final customer = Customer(
        id: widget.customer?.id ?? '', 
        name: _nameController.text.trim(),
        nameHindi: widget.customer?.nameHindi ?? '', 
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        addressHindi: widget.customer?.addressHindi ?? '',
        dailyQuantity: double.parse(_quantityController.text),
        pricePerLiter: _currentPrice,
        milkType: _selectedMilkType!,
        previousBalance: double.tryParse(_balanceController.text) ?? 0.0,
        createdAt: widget.customer?.createdAt ?? DateTime.now(),
        paidUntil: widget.customer?.paidUntil,
      );

      if (widget.customer != null) {
        await _db.updateCustomer(customer);
      } else {
        await _db.addCustomer(customer);
      }
      if (mounted) navigator.pop();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Error saving: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lp = Provider.of<LanguageProvider>(context);
    final isEditing = widget.customer != null;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: AppTheme.scaffoldBg,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Customer' : lp.translate('add_customer'), style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.cardBg.withValues(alpha: 0.75),
        flexibleSpace: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
            child: Container(color: Colors.transparent),
          ),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(
          top: MediaQuery.of(context).padding.top + kToolbarHeight + 16,
          left: 24,
          right: 24,
          bottom: 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTextField(lp.translate('full_name'), _nameController, Icons.person, 'Enter name'),
              const SizedBox(height: 16),
              _buildTextField(lp.translate('phone_number'), _phoneController, Icons.phone, '9876543210', keyboardType: TextInputType.phone, maxLength: 10, validator: (val) {
                if (val == null || val.isEmpty) return 'Required';
                final digitsOnly = val.replaceAll(RegExp(r'\D'), '');
                if (digitsOnly.length != 10) return 'Enter a valid 10-digit number';
                return null;
              }),
              const SizedBox(height: 16),
              _buildTextField(lp.translate('address_en'), _addressController, Icons.location_on, 'Enter address', maxLines: 2),
              const SizedBox(height: 16),
              _buildTextField(lp.translate('daily_qty'), _quantityController, Icons.water_drop, '1.5', keyboardType: TextInputType.number),
              const SizedBox(height: 16),
              // Milk Type Dropdown
              _buildMilkTypeDropdown(lp),
              const SizedBox(height: 16),
              // Auto-populated price display
              _buildPriceDisplay(lp),
              const SizedBox(height: 16),
              _buildTextField(lp.translate('opening_balance'), _balanceController, Icons.account_balance_wallet, '0.0', keyboardType: TextInputType.number),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: _isLoading ? null : _saveCustomer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: _isLoading 
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : Text(isEditing ? 'Update Customer' : lp.translate('save_customer'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMilkTypeDropdown(LanguageProvider lp) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          lp.translate('select_milk_type'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppTheme.inputBg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: _milkPrices.isEmpty
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 12),
                    Text('Loading milk types...', style: TextStyle(color: AppTheme.textSecondary)),
                  ],
                ),
              )
            : DropdownButtonFormField<String>(
                value: _selectedMilkType,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.primary),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.local_drink_rounded, color: AppTheme.inputIcon),
                  filled: true,
                  fillColor: AppTheme.inputBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                hint: const Text('Select Milk Type', style: TextStyle(color: AppTheme.textMuted)),
                dropdownColor: AppTheme.cardBg,
                borderRadius: BorderRadius.circular(16),
                items: _milkPrices.entries.map((entry) {
                  return DropdownMenuItem<String>(
                    value: entry.key,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          entry.key[0].toUpperCase() + entry.key.substring(1),
                          style: const TextStyle(fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '₹${entry.value % 1 == 0 ? entry.value.toInt() : entry.value}/L',
                            style: const TextStyle(
                              color: AppTheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedMilkType = value;
                  });
                },
                validator: (val) => val == null ? 'Please select a milk type' : null,
              ),
        ),
      ],
    );
  }

  Widget _buildPriceDisplay(LanguageProvider lp) {
    final hasSelection = _selectedMilkType != null && _milkPrices.containsKey(_selectedMilkType);
    
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasSelection ? AppTheme.primary.withValues(alpha: 0.08) : AppTheme.inputBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: hasSelection ? AppTheme.primary.withValues(alpha: 0.3) : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: hasSelection ? AppTheme.primary.withValues(alpha: 0.15) : AppTheme.inputBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.currency_rupee,
              color: hasSelection ? AppTheme.primary : AppTheme.inputIcon,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lp.translate('price_per_l'),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                hasSelection ? '₹${_currentPrice % 1 == 0 ? _currentPrice.toInt() : _currentPrice} / Litre' : 'Select a milk type above',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: hasSelection ? 18 : 14,
                  color: hasSelection ? AppTheme.primary : AppTheme.textMuted,
                ),
              ),
            ],
          ),
          const Spacer(),
          if (hasSelection)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, color: Colors.green, size: 14),
                  SizedBox(width: 4),
                  Text('Auto', style: TextStyle(color: Colors.green, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, String hint, {TextInputType? keyboardType, int maxLines = 1, int? maxLength, String? Function(String?)? validator}) {
    return Focus(
      onFocusChange: (hasFocus) {
        setState(() {});
      },
      child: Builder(
        builder: (context) {
          final hasFocus = Focus.of(context).hasFocus;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textSecondary)),
              const SizedBox(height: 8),
              TextFormField(
                controller: controller,
                keyboardType: keyboardType,
                maxLines: maxLines,
                maxLength: maxLength,
                decoration: InputDecoration(
                  hintText: hasFocus ? null : hint,
                  prefixIcon: Icon(icon, color: AppTheme.inputIcon),
                  filled: true,
                  fillColor: AppTheme.inputBg,
                  counterText: '',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                validator: validator ?? (val) => (val == null || val.isEmpty) ? 'Required' : null,
              ),
            ],
          );
        },
      ),
    );
  }
}
