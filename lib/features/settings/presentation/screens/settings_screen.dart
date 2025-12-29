import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_ventures/core/theme/theme_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../services/data/data_service.dart';
import '../../../../services/security/secure_storage_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../auth/presentation/screens/onboarding_screen.dart';
import '../widgets/settings_section.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _selectedCurrency = 'UGX';

  final List<String> _currencies = [
    'UGX', // Ugandan Shilling
    'USD', // US Dollar
    'EUR', // Euro
    'GBP', // British Pound
    'KES', // Kenyan Shilling
    'TZS', // Tanzanian Shilling
    'RWF', // Rwandan Franc
    'ZAR', // South African Rand
    'NGN', // Nigerian Naira
    'GHS', // Ghanaian Cedi
    'EGP', // Egyptian Pound
    'XAF', // Central African CFA Franc
    'XOF', // West African CFA Franc
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final currency = await SecureStorageService.getSelectedCurrency();
    setState(() => _selectedCurrency = currency);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Appearance Section
          SettingsSection(
            title: 'Appearance',
            icon: Icons.palette_outlined,
            children: [
              ListTile(
                leading: const Icon(Icons.dark_mode),
                title: const Text('Dark Mode'),
                trailing: Switch(
                  value: theme.brightness == Brightness.dark,
                  onChanged: (value) async {
                    if (value) {
                      await SecureStorageService.setSelectedTheme('dark');
                      ref.read(themeModeProvider.notifier).state =
                          ThemeMode.dark;
                    } else {
                      await SecureStorageService.setSelectedTheme('light');
                      ref.read(themeModeProvider.notifier).state =
                          ThemeMode.light;
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Currency Section
          SettingsSection(
            title: 'Currency',
            icon: Icons.payments_outlined,
            children: [
              ListTile(
                leading: const Icon(Icons.money),
                title: const Text('Selected Currency'),
                subtitle: Text(_selectedCurrency),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showCurrencySelector(context),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Data Management Section
          SettingsSection(
            title: 'Data Management',
            icon: Icons.storage_outlined,
            children: [
              ListTile(
                leading: const Icon(Icons.file_download),
                title: const Text('Export Data'),
                subtitle: const Text('Download as CSV, Excel or PDF'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showExportDialog(context),
              ),
              ListTile(
                leading: const Icon(Icons.backup),
                title: const Text('Backup Data'),
                subtitle: const Text('Create encrypted backup'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _backupData(context),
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: const Text('Restore Data'),
                subtitle: const Text('Restore from backup file'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _restoreData(context),
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text('Clear All Data',
                    style: TextStyle(color: Colors.red)),
                subtitle: const Text('Delete all transactions and settings'),
                onTap: () => _clearAllData(context),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Security Section
          SettingsSection(
            title: 'Security',
            icon: Icons.lock_outlined,
            children: [
              ListTile(
                leading: const Icon(Icons.fingerprint),
                title: const Text('Biometric Authentication'),
                subtitle: const Text('Enable fingerprint/face unlock'),
                trailing: Switch(
                  value: true,
                  onChanged: (value) {
                    // Toggle biometric
                  },
                ),
              ),
              ListTile(
                leading: const Icon(Icons.lock),
                title: const Text('Change PIN'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Navigate to PIN change
                },
              ),
              ListTile(
                leading: const Icon(Icons.enhanced_encryption),
                title: const Text('Encryption'),
                subtitle: const Text('All data is encrypted at rest'),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // About Section
          SettingsSection(
            title: 'About',
            icon: Icons.info_outlined,
            children: [
              ListTile(
                leading: const Icon(Icons.app_settings_alt),
                title: const Text('App Version'),
                subtitle: const Text('1.0.0'),
              ),
              ListTile(
                leading: const Icon(Icons.description),
                title: const Text('Privacy Policy'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Show privacy policy
                },
              ),
              ListTile(
                leading: const Icon(Icons.gavel),
                title: const Text('Terms of Service'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  // Show terms
                },
              ),
            ],
          ),

          const SizedBox(height: 32),
          Center(
            child: Text(
              'Ventures - Personal Finance Tracker',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showCurrencySelector(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Currency'),
        content: SizedBox(
          width: double.maxFinite,
          height: 400,
          child: ListView.builder(
            itemCount: _currencies.length,
            itemBuilder: (context, index) {
              final currency = _currencies[index];
              return ListTile(
                title: Text(currency),
                trailing: _selectedCurrency == currency
                    ? const Icon(Icons.check, color: Colors.green)
                    : null,
                onTap: () async {
                  await SecureStorageService.setSelectedCurrency(currency);
                  setState(() => _selectedCurrency = currency);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Currency changed to $currency')),
                    );
                  }
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Select what to export:'),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.file_present, color: Colors.green),
              title: const Text('Export as CSV'),
              onTap: () => _exportData(context, ExportFormat.csv),
            ),
            ListTile(
              leading: const Icon(Icons.table_chart, color: Colors.blue),
              title: const Text('Export as Excel'),
              onTap: () => _exportData(context, ExportFormat.excel),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
              title: const Text('Export as PDF'),
              onTap: () => _exportData(context, ExportFormat.pdf),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportData(BuildContext context, ExportFormat format) async {
    try {
      // Show type selector first
      final type = await showDialog<ExportType>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Select Data Type'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: const Text('All Data'),
                onTap: () => Navigator.pop(context, ExportType.all),
              ),
              ListTile(
                title: const Text('Incomes Only'),
                onTap: () => Navigator.pop(context, ExportType.incomes),
              ),
              ListTile(
                title: const Text('Expenses Only'),
                onTap: () => Navigator.pop(context, ExportType.expenses),
              ),
            ],
          ),
        ),
      );

      if (type == null) return;

      // Export data
      final filePath = await DataService.exportData(
        format: format,
        type: type!,
      );

      if (context.mounted) {
        Navigator.pop(context); // Close export dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Export Successful'),
            content: Text('File saved to:\n$filePath'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  DataService.openFile(filePath);
                },
                child: const Text('Open File'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _backupData(BuildContext context) async {
    try {
      final filePath = await DataService.backupData();

      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Backup Successful'),
            content: Text('Encrypted backup saved to:\n$filePath'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  DataService.openFile(filePath);
                },
                child: const Text('View'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
      }
    }
  }

  Future<void> _restoreData(BuildContext context) async {
    // Use file picker to select backup file
    // This would require file_picker package
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Restore feature - select backup file from device')),
    );
  }

  Future<void> _clearAllData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Text(
          'This will delete ALL your data including transactions, budgets, notes, and settings. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // Wipe all app data: database and secure storage
        // Clear database tables inside a transaction
        final db = DriftService.instance;
        await db.transaction(() async {
          await db.delete(db.incomes).go();
          await db.delete(db.expenses).go();
          await db.delete(db.investments).go();
          await db.delete(db.savingsAccounts).go();
          await db.delete(db.creditors).go();
          await db.delete(db.debtors).go();
          await db.delete(db.planningNotes).go();
          await db.delete(db.aIInsights).go();
          await db.delete(db.transactions).go();
          await db.delete(db.budgets).go();
        });
        // Clear secure storage
        final storage = SecureStorageService();
        await storage.clearAll();
        if (context.mounted) {
          // Navigate to onboarding and clear back stack
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const OnboardingScreen()),
            (route) => false,
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to erase data: $e')),
          );
        }
      }
    }
  }
}
