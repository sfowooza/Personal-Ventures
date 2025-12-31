import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_ventures/core/theme/theme_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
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
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('Privacy Policy'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showPrivacyPolicy(context),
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
            InkWell(
              onTap: () {
                Navigator.pop(context);
                _exportData(context, ExportFormat.csv);
              },
              child: const ListTile(
                leading: Icon(Icons.file_present, color: Colors.green),
                title: Text('Export as CSV'),
              ),
            ),
            InkWell(
              onTap: () {
                Navigator.pop(context);
                _exportData(context, ExportFormat.excel);
              },
              child: const ListTile(
                leading: Icon(Icons.table_chart, color: Colors.blue),
                title: Text('Export as Excel'),
              ),
            ),
            InkWell(
              onTap: () {
                Navigator.pop(context);
                _exportData(context, ExportFormat.pdf);
              },
              child: const ListTile(
                leading: Icon(Icons.picture_as_pdf, color: Colors.red),
                title: Text('Export as PDF'),
              ),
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

      // Extract just the filename for display
      final fileName = filePath.split('/').last;

      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Backup Successful'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your data has been backed up to:'),
                const SizedBox(height: 8),
                Text(
                  fileName,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Location:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const Text(
                  '/Android/data/com.inome.inome/files/',
                  style: TextStyle(fontFamily: 'monospace', fontSize: 11),
                ),
                const SizedBox(height: 16),
                const Text(
                  '💡 Save this file to Google Drive, Dropbox, or email it to yourself for safekeeping.',
                  style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                ),
              ],
            ),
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
                child: const Text('View File'),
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
    // Show instructions for restoring data
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'To restore your data:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text('1. Copy your backup file to:'),
            const Text(
              '/Android/data/com.inome.inome/files/',
              style: TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
            const SizedBox(height: 8),
            const Text('2. The backup file is named:'),
            const Text(
              'ventures_backup_YYYY-MM-DDTHH-MM-SS.json',
              style: TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
            const SizedBox(height: 12),
            const Text(
              '3. Enter the backup filename below:',
            ),
            const SizedBox(height: 8),
            TextField(
              decoration: const InputDecoration(
                hintText: 'ventures_backup_2024-01-15T10-30-00.json',
                border: OutlineInputBorder(),
              ),
              onSubmitted: (value) async {
                if (value.isEmpty) return;
                Navigator.pop(context);

                // Show loading dialog
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (context) => const AlertDialog(
                    content: Row(
                      children: [
                        CircularProgressIndicator(),
                        SizedBox(width: 16),
                        Text('Restoring data...'),
                      ],
                    ),
                  ),
                );

                try {
                  final dir = await getExternalStorageDirectory();
                  if (dir == null) throw Exception('External storage not available');

                  final filePath = '${dir.path}/$value';
                  final result = await DataService.restoreData(filePath);

                  if (context.mounted) {
                    Navigator.pop(context); // Close loading dialog

                    if (result['success'] == true) {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Restore Successful'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Backup from: ${result['backup_date']}'),
                              const SizedBox(height: 12),
                              Text('Restored:'),
                              if (result['incomes_restored'] != null)
                                Text('  • ${result['incomes_restored']} incomes'),
                              if (result['expenses_restored'] != null)
                                Text('  • ${result['expenses_restored']} expenses'),
                              if (result['investments_restored'] != null)
                                Text('  • ${result['investments_restored']} investments'),
                              if (result['savings_restored'] != null)
                                Text('  • ${result['savings_restored']} savings'),
                              if (result['creditors_restored'] != null)
                                Text('  • ${result['creditors_restored']} creditors'),
                              if (result['debtors_restored'] != null)
                                Text('  • ${result['debtors_restored']} debtors'),
                              if (result['budgets_restored'] != null)
                                Text('  • ${result['budgets_restored']} budgets'),
                              if (result['notes_restored'] != null)
                                Text('  • ${result['notes_restored']} notes'),
                              const SizedBox(height: 12),
                              const Text(
                                'Note: You will need to set up your PIN again for security.',
                                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
                              ),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(context);
                                // Restart app to apply changes
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(builder: (context) => const OnboardingScreen()),
                                  (route) => false,
                                );
                              },
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Restore failed: ${result['error']}'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                } catch (e) {
                  if (context.mounted) {
                    Navigator.pop(context); // Close loading dialog
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Restore failed: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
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

  void _showPrivacyPolicy(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: const [
              Text(
                'Ventures - Personal Finance Tracker',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 16),
              Text(
                'Last Updated: December 2024',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              SizedBox(height: 20),

              Text(
                '1. Data Storage',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'Ventures is a locally-installed application that stores all your personal and financial data locally on your device. Your data never leaves your device unless you explicitly choose to export or backup it.',
              ),
              SizedBox(height: 16),

              Text(
                '2. Data We Collect',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'The app collects and stores the following information locally on your device:',
              ),
              SizedBox(height: 8),
              Text('• Personal Finance Data:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('  - Income transactions and sources'),
              Text('  - Expense records and categories'),
              Text('  - Investment and savings account details'),
              Text('  - Creditor and debtor information'),
              Text('  - Budget targets and planning notes'),
              SizedBox(height: 8),
              Text('• Security Data:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('  - PIN code for app lock (encrypted with AES-256)'),
              Text('  - App preferences (theme, currency)'),
              SizedBox(height: 16),

              Text(
                '3. PIN Security',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'Your PIN code is encrypted using AES-256 encryption and stored securely on your device using Flutter Secure Storage. The PIN is never transmitted over any network or stored on any external servers.',
              ),
              SizedBox(height: 16),

              Text(
                '4. Data Backup & Export',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'You can choose to export your data as CSV, Excel, or PDF files or create backup files. These files are stored locally on your device. It is your responsibility to handle these files securely if you choose to share or store them elsewhere (cloud storage, email, etc.).',
              ),
              SizedBox(height: 16),

              Text(
                '5. No Online Accounts',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'Ventures does not require you to create an online account. No user data is collected, transmitted, or stored on any external servers. All functionality works completely offline.',
              ),
              SizedBox(height: 16),

              Text(
                '6. Permissions',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text('The app may request the following permissions:'),
              Text('  • Storage: To save export/backup files to your device'),
              SizedBox(height: 16),

              Text(
                '7. Children\'s Privacy',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'This app is not intended for use by children under the age of 13. We do not knowingly collect any data from children.',
              ),
              SizedBox(height: 16),

              Text(
                '8. Data Retention & Deletion',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'You can delete all your data at any time through the "Clear All Data" option in Settings. This will permanently remove all transactions, accounts, PIN, and preferences from your device.',
              ),
              SizedBox(height: 16),

              Text(
                '9. Third-Party Services',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'This app does not integrate with any third-party services that collect your data. Any links to external websites (such as GitHub) are provided for convenience and are not covered by this privacy policy.',
              ),
              SizedBox(height: 16),

              Text(
                '10. Changes to This Policy',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'We may update this privacy policy from time to time. Any changes will be reflected in this section of the app.',
              ),
              SizedBox(height: 16),

              Text(
                '11. Contact Us',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'If you have questions about this privacy policy or how your data is handled, please visit our GitHub repository: https://github.com/sfowooza',
              ),
              SizedBox(height: 20),

              Text(
                'By using Ventures, you agree to this privacy policy and the handling of your data as described above.',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
