import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/company.dart';
import '../services/database_service.dart';
import '../providers/language_provider.dart';
import '../theme/app_theme.dart';
import 'dart:ui';
import 'company_bills_screen.dart';

class CompaniesScreen extends StatefulWidget {
  const CompaniesScreen({super.key});

  @override
  State<CompaniesScreen> createState() => _CompaniesScreenState();
}

class _CompaniesScreenState extends State<CompaniesScreen> {
  final DatabaseService _db = DatabaseService();
  String _filterQuery = '';
  late final Stream<List<Company>> _companiesStream;

  @override
  void initState() {
    super.initState();
    _companiesStream = _db.getCompanies();
  }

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
          lp.translate('companies'),
          style: const TextStyle(fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
        ),
        iconTheme: const IconThemeData(color: AppTheme.primary),
      ),
      body: Column(
        children: [
          const SizedBox(height: kToolbarHeight + 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildSearchField(lp),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<List<Company>>(
              stream: _companiesStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                final companies = snapshot.data ?? [];
                final filteredCompanies = companies.where((c) => 
                  c.name.toLowerCase().contains(_filterQuery.toLowerCase())
                ).toList();

                if (filteredCompanies.isEmpty) {
                  return _buildEmptyState(lp);
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(left: 20, right: 20, top: 10, bottom: 100),
                  itemCount: filteredCompanies.length,
                  itemBuilder: (context, index) => _buildCompanyCard(context, lp, filteredCompanies[index]),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 90.0), // Padding to avoid overlapping with BottomNavigationBar
        child: FloatingActionButton.extended(
          onPressed: () => _showAddCompanyDialog(context, lp),
          icon: const Icon(Icons.business_rounded),
          label: Text(lp.translate('add_company')),
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildSearchField(LanguageProvider lp) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.subtleShadow,
      ),
      child: TextField(
        onChanged: (value) => setState(() => _filterQuery = value),
        decoration: InputDecoration(
          hintText: lp.translate('search_company'),
          prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primary),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
      ),
    );
  }

  Widget _buildEmptyState(LanguageProvider lp) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.business_outlined, size: 80, color: AppTheme.textMuted.withValues(alpha: 0.2)),
          const SizedBox(height: 16),
          Text(
            lp.translate('record_not_found'),
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildCompanyCard(BuildContext context, LanguageProvider lp, Company company) {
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
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CompanyBillsScreen(company: company),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.business, color: AppTheme.primary, size: 30),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          company.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showAddCompanyDialog(BuildContext context, LanguageProvider lp) {
    final nameController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              lp.translate('add_company'), 
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)
            ),
            const SizedBox(height: 24),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: lp.translate('company_name'),
                filled: true,
                fillColor: AppTheme.inputBg,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () async {
                  if (nameController.text.trim().isEmpty) return;
                  
                  final navigator = Navigator.of(context);
                  
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => const Center(child: CircularProgressIndicator()),
                  );
                  
                  try {
                    final company = Company(
                      id: '',
                      name: nameController.text.trim(),
                    );

                    await _db.addCompany(company);
                    if (context.mounted) {
                      navigator.pop(); // Pop loading dialog
                      navigator.pop(); // Pop bottom sheet
                    }
                  } catch (e) {
                    if (context.mounted) {
                      navigator.pop(); // Pop loading dialog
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
    );
  }
}
