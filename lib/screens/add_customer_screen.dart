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
  late final TextEditingController _priceController;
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
    _priceController = TextEditingController(text: widget.customer?.pricePerLiter.toString() ?? '');
    _balanceController = TextEditingController(text: widget.customer != null ? widget.customer!.previousBalance.toString() : '');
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

  Future<void> _saveCustomer() async {
    if (!_formKey.currentState!.validate()) return;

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
        pricePerLiter: double.parse(_priceController.text),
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
              _buildTextField(lp.translate('phone_number'), _phoneController, Icons.phone, '9876543210', keyboardType: TextInputType.phone),
              const SizedBox(height: 16),
              _buildTextField(lp.translate('address_en'), _addressController, Icons.location_on, 'Enter address', maxLines: 2),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(lp.translate('daily_qty'), _quantityController, Icons.water_drop, '1.5', keyboardType: TextInputType.number),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTextField(lp.translate('price_per_l'), _priceController, Icons.currency_rupee, '64', keyboardType: TextInputType.number),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('Quick Select Milk Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.textSecondary)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: _milkPrices.keys.map((type) => ChoiceChip(
                  label: Text(type[0].toUpperCase() + type.substring(1)),
                  selected: _selectedMilkType == type,
                  onSelected: (selected) {
                    setState(() {
                      _selectedMilkType = selected ? type : null;
                      if (selected) {
                        _priceController.text = _milkPrices[type].toString();
                      }
                    });
                  },
                  selectedColor: AppTheme.primary.withValues(alpha: 0.2),
                  checkmarkColor: AppTheme.primary,
                  labelStyle: TextStyle(color: _selectedMilkType == type ? AppTheme.primary : AppTheme.textPrimary, fontWeight: FontWeight.bold),
                )).toList(),
              ),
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

  Widget _buildTextField(String label, TextEditingController controller, IconData icon, String hint, {TextInputType? keyboardType, int maxLines = 1}) {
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
                decoration: InputDecoration(
                  hintText: hasFocus ? null : hint,
                  prefixIcon: Icon(icon, color: AppTheme.inputIcon),
                  filled: true,
                  fillColor: AppTheme.inputBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                ),
                validator: (val) => (val == null || val.isEmpty) ? 'Required' : null,
              ),
            ],
          );
        },
      ),
    );
  }
}
