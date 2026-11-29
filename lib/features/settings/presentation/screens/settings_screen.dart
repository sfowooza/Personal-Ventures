import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';
import 'package:personal_ventures/core/theme/theme_provider.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:personal_ventures/core/constants/text_styles.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../services/data/data_service.dart';
import '../../../../services/security/secure_storage_service.dart';
import '../../../../services/security/biometric_service.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../services/currency/exchange_rate_service.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../services/google_sheets_service.dart';
import '../../../../services/sheets/google_sheets_sync_service.dart';
import '../../../../services/sheets/sheets_auto_sync.dart';
import '../../../../services/sheets/sheets_scope.dart';
import '../../../../services/notifications/notification_service.dart';
import '../../../../services/backup/backup_registry.dart';
import '../../../../services/backup/backup_service.dart';
import '../../../../services/backup/models/backup_manifest.dart';
import '../../../../core/state/state_refresh_service.dart';
import '../../../../utils/secure_logger.dart';
import '../../../auth/presentation/screens/onboarding_screen.dart';
import '../../../auth/presentation/screens/pin_setup_screen.dart';
import '../widgets/settings_section.dart';
import 'notification_settings_screen.dart';
import 'odoo_login_screen.dart';
import '../../../../core/theme/page_routes.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  String _selectedCurrency = 'UGX';
  String? _lastExportDate;
  String? _lastExportPath;
  bool _biometricEnabled = false;
  String _appVersion = '';
  final BiometricService _biometricService = BiometricService();

  // --- Google Sheets scoped sync state ---
  final GoogleSheetsSyncService _sheetsSync = GoogleSheetsSyncService.instance;
  final SheetsAutoSyncNotifier _sheetsNotifier =
      SheetsAutoSyncNotifier.instance;
  List<SheetsScope> _sheetScopes = <SheetsScope>[SheetsScope.personal];
  SheetsScope _selectedSheetScope = SheetsScope.personal;
  String? _sheetsEmail;
  bool _sheetsSignedIn = false;
  bool _sheetsAutoSync = false;
  DateTime? _sheetsLastSync;
  bool _sheetsBusy = false;
  String? _sheetsError;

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
    _loadSheetsSettings();
  }

  /// Load Gmail status, the Personal + business scope list, and the stored
  /// auto-sync / last-sync values for the selected scope.
  Future<void> _loadSheetsSettings() async {
    try {
      final businesses = await DriftService.instance
          .select(
            DriftService.instance.businesses,
          )
          .get();
      final scopes = <SheetsScope>[
        SheetsScope.personal,
        ...businesses.map(
          (b) => SheetsScope.business(b.id, name: b.name),
        ),
      ];
      // Sign-in status must never prevent the scope list from loading —
      // business scopes come straight from the local database.
      var signedIn = false;
      String? email;
      try {
        signedIn = await _sheetsSync.isSignedIn();
        email = signedIn ? await _sheetsSync.currentEmail() : null;
      } catch (e) {
        SecureLogger.warning('Could not read Google sign-in status: $e');
      }
      var selected = await _sheetsSync.loadSelectedScope(email: email) ??
          SheetsScope.personal;
      selected = scopes.firstWhere(
        (s) => s.scopeKey == selected.scopeKey,
        orElse: () => selected,
      );
      final auto = email != null
          ? await _sheetsSync.isAutoSyncEnabled(selected, email: email)
          : false;
      final last = email != null
          ? await _sheetsSync.lastSync(selected, email: email)
          : null;
      if (!mounted) return;
      setState(() {
        _sheetScopes = scopes;
        _selectedSheetScope = selected;
        _sheetsSignedIn = signedIn;
        _sheetsEmail = email;
        _sheetsAutoSync = auto;
        _sheetsLastSync = last;
      });
      await _sheetsNotifier.selectScope(selected);
    } catch (e) {
      SecureLogger.warning('Could not load Sheets settings: $e');
    }
  }

  Future<void> _loadSettings() async {
    final currency = await SecureStorageService.getSelectedCurrency();
    final exportDate = await SecureStorageService.getLastExportDate();
    final exportPath = await SecureStorageService.getLastExportPath();
    final biometricEnabled = await SecureStorageService.getBiometricEnabled();
    String version = '';
    try {
      final info = await PackageInfo.fromPlatform();
      version = '${info.version}+${info.buildNumber}';
    } catch (_) {
      version = 'unknown';
    }
    if (mounted) {
      setState(() {
        _selectedCurrency = currency;
        _lastExportDate = exportDate;
        _lastExportPath = exportPath;
        _biometricEnabled = biometricEnabled;
        _appVersion = version;
      });
    }
  }

  Future<void> _saveExportInfo(String filePath) async {
    final now = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
    await SecureStorageService.setLastExportDate(now);
    await SecureStorageService.setLastExportPath(filePath);
    if (mounted) {
      setState(() {
        _lastExportDate = now;
        _lastExportPath = filePath;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Watch rates so saving one immediately refreshes this screen.
    final rates =
        ref.watch(exchangeRatesProvider).value ?? const <String, double>{};
    final rateTimestamps = ref.watch(exchangeRateTimestampsProvider).value ??
        const <String, DateTime>{};
    final reduceMotion = useReducedMotion(context);

    Widget enter(Widget child, {int delay = 0, bool fadeOnly = false}) {
      if (reduceMotion) return child;
      final animated = child
          .animate(delay: Duration(milliseconds: delay))
          .fadeIn(duration: AppTheme.normalAnimation);
      return fadeOnly
          ? animated
          : animated.slideY(
              begin: 0.1,
              end: 0,
              curve: AppTheme.easeOutCurve,
            );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: Container(
        color: theme.colorScheme.surface,
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          children: [
            // Appearance Section
            enter(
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
              delay: 0,
            ),

            const SizedBox(height: AppTheme.sectionGap),

            // Currency Section
            enter(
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
              delay: 50,
            ),

            const SizedBox(height: AppTheme.sectionGap),

            // Exchange Rates Section — manual, no network lookups
            enter(
              SettingsSection(
                title: 'Exchange Rates',
                icon: Icons.currency_exchange,
                children: [
                  ListTile(
                    leading: const Icon(Icons.currency_exchange),
                    title: const Text('Exchange Rates'),
                    subtitle: const Text(
                        'Manual UGX rates used for reports and totals'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showExchangeRatesDialog(
                        context, rates, rateTimestamps),
                  ),
                ],
              ),
              delay: 100,
            ),

            const SizedBox(height: AppTheme.sectionGap),

            // Data Management Section
            enter(
              SettingsSection(
                title: 'Data Management',
                icon: Icons.storage_outlined,
                children: [
                  // Exports are plain, readable files (CSV/PDF unencrypted,
                  // Excel already unencrypted) — no encryption implied here.
                  ListTile(
                    leading: const Icon(Icons.file_download),
                    title: const Text('Export Data'),
                    subtitle: const Text('Download as CSV, Excel or PDF'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showExportDialog(context),
                  ),
                  // Export History
                  if (_lastExportDate != null) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.history,
                                  size: 16,
                                  color: theme.colorScheme.onSurfaceVariant),
                              const SizedBox(width: 8),
                              Text(
                                'Last Export',
                                style: AppTextStyles.label(context).copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spaceXs),
                          Text(
                            _lastExportDate!,
                            style: AppTextStyles.label(context),
                          ),
                          if (_lastExportPath != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                _getDisplayPath(_lastExportPath!),
                                style: AppTextStyles.label(context).copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                  ListTile(
                    leading: const Icon(Icons.backup),
                    title: const Text('Backup Data'),
                    // Plain JSON backup file — distinct from the unencrypted exports above.
                    subtitle: const Text('Create a JSON backup file'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _backupData(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.history),
                    title: const Text('Backup History'),
                    subtitle: const Text('View and restore previous backups'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showBackupHistory(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.cloud_upload, color: Colors.blue),
                    title: const Text('One-time Sheets export (legacy)'),
                    subtitle: const Text(
                        'Creates a new timestamped sheet each time — for a '
                        'reusable, auto-updating sheet use "Google Sheets sync" below'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _backupToGoogleSheetsDirect(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.cloud_sync, color: Colors.purple),
                    title: const Text('Odoo Cloud Sync'),
                    subtitle: const Text('Login & sync with Odoo 18'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      NavigatorExtension.pushSlideRight(
                        context,
                        const OdooLoginScreen(),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.email, color: Colors.red),
                    title: const Text('Email Backup'),
                    subtitle: const Text('Send backup file via Gmail/Email'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _emailBackup(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.restore),
                    title: const Text('Restore Data'),
                    subtitle: const Text('Restore from backup file'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _restoreData(context),
                  ),
                  ListTile(
                    leading:
                        const Icon(Icons.delete_forever, color: Colors.red),
                    title: Text('Clear All Data',
                        style: AppTextStyles.body(context)
                            .copyWith(color: Colors.red)),
                    subtitle:
                        const Text('Delete all transactions and settings'),
                    onTap: () => _clearAllData(context),
                  ),
                ],
              ),
              delay: 150,
            ),

            const SizedBox(height: AppTheme.sectionGap),

            // Google Sheets sync Section (per-user, per-scope, automatic)
            enter(
              SettingsSection(
                title: 'Google Sheets sync',
                icon: Icons.sync,
                children: [
                  ListTile(
                    leading: Icon(
                      _sheetsSignedIn ? Icons.account_circle : Icons.login,
                      color: _sheetsSignedIn ? Colors.green : Colors.blue,
                    ),
                    title: Text(_sheetsSignedIn
                        ? 'Signed in as ${_sheetsEmail ?? 'Google account'}'
                        : 'Sign in with Gmail'),
                    subtitle: Text(_sheetsSignedIn
                        ? 'Tap to disconnect (your sheets stay in Drive)'
                        : 'Required to sync to your own spreadsheet'),
                    trailing: _sheetsBusy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(_sheetsSignedIn
                            ? Icons.logout
                            : Icons.chevron_right),
                    onTap:
                        _sheetsBusy ? null : () => _toggleSheetsSignIn(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.folder_special),
                    title: const Text('Sync scope'),
                    subtitle: Text(
                        'One spreadsheet per scope: ${_selectedSheetScope.label}'),
                    trailing: DropdownButton<SheetsScope>(
                      value: _selectedSheetScope,
                      underline: const SizedBox.shrink(),
                      items: _sheetScopes
                          .map(
                            (scope) => DropdownMenuItem<SheetsScope>(
                              value: scope,
                              child: Text(scope.label),
                            ),
                          )
                          .toList(),
                      onChanged: _sheetsBusy
                          ? null
                          : (scope) {
                              if (scope != null) _changeSheetsScope(scope);
                            },
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.auto_mode),
                    title: const Text('Auto-sync changes'),
                    subtitle: const Text(
                        'Push edits to the selected sheet automatically '
                        '(about 2 seconds after the last change)'),
                    trailing: Switch(
                      value: _sheetsAutoSync,
                      onChanged: (!_sheetsSignedIn || _sheetsBusy)
                          ? null
                          : (value) => _toggleSheetsAutoSync(value),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.sync),
                    title: const Text('Sync now'),
                    subtitle: Text(_sheetsBusy
                        ? 'Syncing…'
                        : 'Rewrite all tabs with current ${_selectedSheetScope.label} data'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: (!_sheetsSignedIn || _sheetsBusy)
                        ? null
                        : () => _syncSheetsNow(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.open_in_new),
                    title: const Text('Open spreadsheet'),
                    subtitle: const Text('Open your sheet in the browser'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openSheetsSpreadsheet(context),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Last sync: ${_formatSheetsLastSync()}',
                          style: AppTextStyles.label(context).copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (_sheetsError != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _sheetsError!,
                              style: AppTextStyles.label(context).copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              delay: 175,
            ),

            const SizedBox(height: AppTheme.sectionGap),

            // Notifications Section
            enter(
              SettingsSection(
                title: 'Notifications',
                icon: Icons.notifications_outlined,
                children: [
                  ListTile(
                    leading: const Icon(Icons.settings),
                    title: const Text('Notification Settings'),
                    subtitle: const Text('Manage alerts and reminders'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      NavigatorExtension.pushSlideRight(
                        context,
                        const NotificationSettingsScreen(),
                      );
                    },
                  ),
                ],
              ),
              delay: 200,
            ),

            const SizedBox(height: AppTheme.sectionGap),

            // Security Section
            enter(
              SettingsSection(
                title: 'Security',
                icon: Icons.lock_outlined,
                children: [
                  ListTile(
                    leading: const Icon(Icons.fingerprint),
                    title: const Text('Biometric Authentication'),
                    subtitle: const Text('Enable fingerprint/face unlock'),
                    trailing: Switch(
                      value: _biometricEnabled,
                      onChanged: (value) async {
                        if (value) {
                          final canCheck =
                              await _biometricService.canCheckBiometrics();
                          if (canCheck) {
                            final authenticated =
                                await _biometricService.authenticate(
                              localizedReason:
                                  'Enable biometric authentication',
                            );
                            if (authenticated) {
                              await SecureStorageService.setBiometricEnabled(
                                  true);
                              setState(() => _biometricEnabled = true);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Biometric authentication enabled')),
                                );
                              }
                            } else {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Authentication failed')),
                                );
                              }
                            }
                          } else {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Biometric not available on this device')),
                              );
                            }
                          }
                        } else {
                          await SecureStorageService.setBiometricEnabled(false);
                          setState(() => _biometricEnabled = false);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text(
                                      'Biometric authentication disabled')),
                            );
                          }
                        }
                      },
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.lock),
                    title: const Text('Change PIN'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      NavigatorExtension.pushSlideRight(
                        context,
                        const PinSetupScreen(
                          isChangingPin: true,
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.enhanced_encryption),
                    title: const Text('Encryption'),
                    subtitle: const Text('All data is encrypted at rest'),
                  ),
                ],
              ),
              delay: 250,
            ),

            const SizedBox(height: AppTheme.sectionGap),

            // About Section
            enter(
              SettingsSection(
                title: 'About',
                icon: Icons.info_outlined,
                children: [
                  ListTile(
                    leading: const Icon(Icons.app_settings_alt),
                    title: const Text('App Version'),
                    subtitle:
                        Text(_appVersion.isEmpty ? 'Loading…' : _appVersion),
                  ),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy Policy'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showPrivacyPolicy(context),
                  ),
                ],
              ),
              delay: 300,
            ),

            const SizedBox(height: AppTheme.spaceXl),
            enter(
              Center(
                child: Text(
                  'Ventures - Personal Finance Tracker',
                  style: AppTextStyles.label(context).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              delay: 350,
              fadeOnly: true,
            ),
            const SizedBox(height: AppTheme.spaceMd),
          ],
        ),
      ),
    );
  }

  /// Manually enter the UGX value of one unit of each foreign currency.
  /// Nothing here fetches rates from the network.
  void _showExchangeRatesDialog(
    BuildContext context,
    Map<String, double> rates,
    Map<String, DateTime> timestamps,
  ) {
    showDialog<int>(
      context: context,
      builder: (_) => _ExchangeRatesDialog(
        rates: rates,
        timestamps: timestamps,
      ),
    ).then((saved) {
      if (!context.mounted || saved == null || saved <= 0) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved $saved exchange rate(s)')),
      );
    });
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
      builder: (dialogContext) => AlertDialog(
        title: const Text('Export Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Choose how you want to export your data:',
              style: AppTextStyles.body(context),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.table_view, color: Colors.deepPurple),
              title: const Text('Excel Workbook (All Data)'),
              subtitle: const Text('Multi-sheet .xlsx with all financial data'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(dialogContext);
                _exportExcelMultiSheet(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.folder, color: Colors.blue),
              title: const Text('Save to Device'),
              subtitle: const Text('Export as CSV, Excel, or PDF file'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(dialogContext);
                _showLocalExportDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.red),
              title: const Text('Email Export'),
              subtitle: const Text('Export & send via email'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(dialogContext);
                _showEmailExportDialog(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cloud_upload, color: Colors.green),
              title: const Text('Google Sheets (one-time export)'),
              subtitle: const Text(
                  'Creates a new sheet — see "Google Sheets sync" for continuous sync'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(dialogContext);
                _backupToGoogleSheetsDirect(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.email, color: Colors.red),
              title: const Text('Email Backup'),
              subtitle: const Text('Send backup file via email'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(dialogContext);
                _emailBackup(context);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showEmailExportDialog(BuildContext context) {
    final emailController = TextEditingController();
    ExportFormat selectedFormat = ExportFormat.excel;
    ExportType selectedType = ExportType.all;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (builderContext, setDialogState) => AlertDialog(
          title: const Text('Email Export'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Enter recipient email:'),
                const SizedBox(height: 8),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'franksendowooza@gmail.com',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 16),
                const Text('Select format:'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Excel'),
                      selected: selectedFormat == ExportFormat.excel,
                      onSelected: (selected) {
                        setDialogState(
                            () => selectedFormat = ExportFormat.excel);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('CSV'),
                      selected: selectedFormat == ExportFormat.csv,
                      onSelected: (selected) {
                        setDialogState(() => selectedFormat = ExportFormat.csv);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('PDF'),
                      selected: selectedFormat == ExportFormat.pdf,
                      onSelected: (selected) {
                        setDialogState(() => selectedFormat = ExportFormat.pdf);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Select data:'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All'),
                      selected: selectedType == ExportType.all,
                      onSelected: (selected) {
                        setDialogState(() => selectedType = ExportType.all);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Incomes'),
                      selected: selectedType == ExportType.incomes,
                      onSelected: (selected) {
                        setDialogState(() => selectedType = ExportType.incomes);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Expenses'),
                      selected: selectedType == ExportType.expenses,
                      onSelected: (selected) {
                        setDialogState(
                            () => selectedType = ExportType.expenses);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Note: A share dialog will open after export. You can then select your email app to send.',
                  style: AppTextStyles.label(context)
                      .copyWith(fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                final email = emailController.text.trim();
                if (email.isEmpty) {
                  ScaffoldMessenger.of(builderContext).showSnackBar(
                    const SnackBar(content: Text('Please enter email address')),
                  );
                  return;
                }

                Navigator.pop(dialogContext);

                // Show loading
                if (context.mounted) {
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (ctx) => const AlertDialog(
                      content: Row(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(width: 16),
                          Text('Exporting...'),
                        ],
                      ),
                    ),
                  );
                }

                try {
                  final result = await DataService.exportAndEmail(
                    format: selectedFormat,
                    type: selectedType,
                    recipientEmail: email,
                  );

                  if (context.mounted) {
                    Navigator.pop(context);

                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(result['success']
                            ? 'Export ready! Use share dialog to send to $email'
                            : 'Export failed: ${result['error']}'),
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
              },
              icon: const Icon(Icons.send),
              label: const Text('Export & Send'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportExcelMultiSheet(BuildContext context) async {
    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Text('Generating Excel workbook...'),
          ],
        ),
      ),
    );

    try {
      final filePath = await DataService.exportToExcelMultiSheet();
      if (!mounted) return;
      Navigator.pop(context); // dismiss loading

      // Show success dialog with share option
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green),
              SizedBox(width: 8),
              Text('Export Successful'),
            ],
          ),
          content: Text(
            'Excel workbook saved with sheets:\n'
            '• Incomes • Expenses • Investments\n'
            '• Savings • Creditors • Debtors\n'
            '• Businesses • Transactions • Summary\n\n'
            'File: ${filePath.split('/').last}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await Share.shareXFiles(
                  [
                    XFile(filePath,
                        mimeType:
                            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet')
                  ],
                  subject: 'Ventures Financial Export',
                );
              },
              child: const Text('Share'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context); // dismiss loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showLocalExportDialog(BuildContext context) {
    bool useCustomLocation = false;
    String? customPath;
    ExportFormat? selectedFormat;

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (builderContext, setDialogState) => AlertDialog(
          title: const Text('Export to Device'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Select export format:'),
              const SizedBox(height: 8),
              InkWell(
                onTap: () {
                  setDialogState(() {
                    selectedFormat = ExportFormat.csv;
                  });
                },
                child: ListTile(
                  leading: Icon(
                    Icons.file_present,
                    color: selectedFormat == ExportFormat.csv
                        ? Theme.of(builderContext).colorScheme.primary
                        : Colors.green,
                  ),
                  title: const Text('Export as CSV'),
                  dense: true,
                  selected: selectedFormat == ExportFormat.csv,
                  selectedTileColor:
                      Theme.of(builderContext).colorScheme.primaryContainer,
                ),
              ),
              InkWell(
                onTap: () {
                  setDialogState(() {
                    selectedFormat = ExportFormat.excel;
                  });
                },
                child: ListTile(
                  leading: Icon(
                    Icons.table_chart,
                    color: selectedFormat == ExportFormat.excel
                        ? Theme.of(builderContext).colorScheme.primary
                        : Colors.blue,
                  ),
                  title: const Text('Export as Excel'),
                  dense: true,
                  selected: selectedFormat == ExportFormat.excel,
                  selectedTileColor:
                      Theme.of(builderContext).colorScheme.primaryContainer,
                ),
              ),
              InkWell(
                onTap: () {
                  setDialogState(() {
                    selectedFormat = ExportFormat.pdf;
                  });
                },
                child: ListTile(
                  leading: Icon(
                    Icons.picture_as_pdf,
                    color: selectedFormat == ExportFormat.pdf
                        ? Theme.of(builderContext).colorScheme.primary
                        : Colors.red,
                  ),
                  title: const Text('Export as PDF'),
                  dense: true,
                  selected: selectedFormat == ExportFormat.pdf,
                  selectedTileColor:
                      Theme.of(builderContext).colorScheme.primaryContainer,
                ),
              ),
              const Divider(),
              Row(
                children: [
                  Switch(
                    value: useCustomLocation,
                    onChanged: (value) async {
                      if (value) {
                        final path = await _selectExportFolder();
                        if (path != null) {
                          setDialogState(() {
                            useCustomLocation = true;
                            customPath = path;
                          });
                        }
                      } else {
                        setDialogState(() {
                          useCustomLocation = false;
                          customPath = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Choose custom folder'),
                  ),
                ],
              ),
              if (useCustomLocation && customPath != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 16),
                  child: Text(
                    'Selected: ${_getDisplayPath(customPath!)}',
                    style: AppTextStyles.label(builderContext).copyWith(
                      color:
                          Theme.of(builderContext).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: selectedFormat == null
                  ? null
                  : () async {
                      final type = await showDialog<ExportType>(
                        context: builderContext,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Select Data Type'),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ListTile(
                                title: const Text('All Data'),
                                onTap: () => Navigator.pop(ctx, ExportType.all),
                              ),
                              ListTile(
                                title: const Text('Incomes Only'),
                                onTap: () =>
                                    Navigator.pop(ctx, ExportType.incomes),
                              ),
                              ListTile(
                                title: const Text('Expenses Only'),
                                onTap: () =>
                                    Navigator.pop(ctx, ExportType.expenses),
                              ),
                              ListTile(
                                title: const Text('Savings Only'),
                                onTap: () =>
                                    Navigator.pop(ctx, ExportType.savings),
                              ),
                              ListTile(
                                title: const Text('Debtors Only'),
                                onTap: () =>
                                    Navigator.pop(ctx, ExportType.debtors),
                              ),
                              ListTile(
                                title: const Text('Creditors Only'),
                                onTap: () =>
                                    Navigator.pop(ctx, ExportType.creditors),
                              ),
                              ListTile(
                                title: const Text('Investments Only'),
                                onTap: () =>
                                    Navigator.pop(ctx, ExportType.investments),
                              ),
                              ListTile(
                                title: const Text('Businesses Only'),
                                onTap: () =>
                                    Navigator.pop(ctx, ExportType.businesses),
                              ),
                              ListTile(
                                title: const Text('Transactions Only'),
                                onTap: () =>
                                    Navigator.pop(ctx, ExportType.transactions),
                              ),
                            ],
                          ),
                        ),
                      );

                      if (type == null) return;

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }

                      if (context.mounted) {
                        await _performExport(context, selectedFormat!, type,
                            useCustomLocation, customPath);
                      }
                    },
              child: const Text('Export'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  Future<String?> _selectExportFolder() async {
    try {
      final result = await FilePicker.platform.getDirectoryPath();
      return result;
    } catch (e) {
      return null;
    }
  }

  String _getDisplayPath(String path) {
    // Shorten the path for display
    if (path.length > 50) {
      return '...${path.substring(path.length - 47)}';
    }
    return path;
  }

  Future<void> _exportData(
    BuildContext context,
    ExportFormat format,
    bool useCustomLocation,
    String? customPath,
  ) async {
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
              ListTile(
                title: const Text('Savings Only'),
                onTap: () => Navigator.pop(context, ExportType.savings),
              ),
              ListTile(
                title: const Text('Debtors Only'),
                onTap: () => Navigator.pop(context, ExportType.debtors),
              ),
              ListTile(
                title: const Text('Creditors Only'),
                onTap: () => Navigator.pop(context, ExportType.creditors),
              ),
              ListTile(
                title: const Text('Investments Only'),
                onTap: () => Navigator.pop(context, ExportType.investments),
              ),
            ],
          ),
        ),
      );

      if (type == null) return;

      await _performExport(
          context, format, type, useCustomLocation, customPath);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _performExport(
    BuildContext context,
    ExportFormat format,
    ExportType type,
    bool useCustomLocation,
    String? customPath,
  ) async {
    // Show loading dialog with progress
    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Exporting Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(color: Colors.blue),
            const SizedBox(height: 16),
            Icon(Icons.download, size: 48, color: Colors.blue),
            const SizedBox(height: 16),
            Text(
                'Exporting ${_getTypeName(type)} as ${_getFormatName(format)}...'),
            const SizedBox(height: 8),
            Text(
              'Please wait...',
              style: AppTextStyles.label(context).copyWith(color: Colors.grey),
            ),
          ],
        ),
      ),
    );

    try {
      debugPrint('[_performExport] Starting export: $type as $format');

      // Export data with progress callback
      final filePath = await DataService.exportData(
        format: format,
        type: type,
        customPath: customPath,
      );

      debugPrint('[_performExport] Export completed: $filePath');

      // Save export info for history
      await _saveExportInfo(filePath);

      debugPrint('[_performExport] Export info saved');

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog

        // Show success dialog with file info
        if (context.mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Export Successful'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle, color: Colors.green, size: 48),
                  const SizedBox(height: 16),
                  const Text('File saved to:'),
                  const SizedBox(height: 8),
                  Text(
                    filePath,
                    style: AppTextStyles.label(context)
                        .copyWith(fontFamily: 'monospace'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'You can open this file on any device (phone, laptop) to view your data.',
                    style: AppTextStyles.label(context)
                        .copyWith(fontStyle: FontStyle.italic),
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
                  child: const Text('Open File'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      // Always try to close loading dialog on error
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  String _getTypeName(ExportType type) {
    switch (type) {
      case ExportType.all:
        return 'All Data';
      case ExportType.incomes:
        return 'Incomes';
      case ExportType.expenses:
        return 'Expenses';
      case ExportType.savings:
        return 'Savings';
      case ExportType.debtors:
        return 'Debtors';
      case ExportType.creditors:
        return 'Creditors';
      case ExportType.investments:
        return 'Investments';
      case ExportType.businesses:
        return 'Businesses';
      case ExportType.transactions:
        return 'Transactions';
    }
  }

  String _getFormatName(ExportFormat format) {
    switch (format) {
      case ExportFormat.csv:
        return 'CSV';
      case ExportFormat.excel:
        return 'Excel';
      case ExportFormat.pdf:
        return 'PDF';
    }
  }

  Future<void> _emailBackup(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Email Backup'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.email, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'This will create a backup file and open your email app to send it to yourself.',
            ),
            const SizedBox(height: 12),
            Text(
              'You can then save the attachment to your Gmail or any cloud storage.',
              style: AppTextStyles.label(context),
            ),
            const SizedBox(height: 8),
            Text(
              'Data included:\n• Incomes & Expenses\n• Investments & Savings\n• Creditors & Debtors\n• Budgets & Notes',
              style: AppTextStyles.label(context),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.email),
            label: const Text('Create & Email'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    if (!context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Creating backup...'),
          ],
        ),
      ),
    );

    try {
      final filePath = await DataService.backupData();

      final fileName = filePath.split('/').last;

      if (context.mounted) {
        Navigator.pop(context);

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Backup Ready'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, size: 48, color: Colors.green),
                const SizedBox(height: 16),
                Text('Backup file: $fileName'),
                const SizedBox(height: 16),
                const Text(
                  'Click "Send Email" to open your email app and send this backup to yourself.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  try {
                    await DataService.shareBackupFile(filePath);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to open email: $e')),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.send),
                label: const Text('Send Email'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ------------------------------------------------------------------
  // Scoped Google Sheets sync helpers
  // ------------------------------------------------------------------
  String _formatSheetsLastSync() {
    final last = _sheetsLastSync;
    if (last == null) return 'never';
    return DateFormat('yyyy-MM-dd HH:mm').format(last);
  }

  void _setSheetsBusy(bool busy) {
    if (!mounted) return;
    setState(() => _sheetsBusy = busy);
  }

  void _showSheetsError(String message) {
    if (!mounted) return;
    setState(() => _sheetsError = message);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 6),
      ),
    );
  }

  Future<void> _toggleSheetsSignIn(BuildContext context) async {
    if (_sheetsSignedIn) {
      _setSheetsBusy(true);
      try {
        await _sheetsSync.signOut();
        _sheetsNotifier.stop();
        await _sheetsNotifier.start();
        if (mounted) {
          setState(() {
            _sheetsSignedIn = false;
            _sheetsEmail = null;
            _sheetsAutoSync = false;
            _sheetsLastSync = null;
            _sheetsError = null;
          });
        }
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('Signed out. Your spreadsheets stay in Drive.')),
          );
        }
      } catch (e) {
        _showSheetsError('Sign out failed: $e');
      } finally {
        _setSheetsBusy(false);
      }
      return;
    }

    if (!GoogleSheetsService.isOAuthConfigured) {
      _showSheetsError(
          'OAuth client ID not configured. Add GOOGLE_CLIENT_ID to .env '
          'and rebuild the app.');
      return;
    }

    _setSheetsBusy(true);
    try {
      final signedIn = await GoogleSheetsService.signIn();
      if (!signedIn) {
        _showSheetsError(
            'Google sign-in was cancelled or failed. Check the Google Cloud '
            'Console configuration and that a Gmail account is on this device.');
        return;
      }
      final result = await _sheetsSync.syncScope(_selectedSheetScope);
      if (!result.success) {
        _showSheetsError(result.error ?? 'Sync failed.');
      }
      await _loadSheetsSettings();
      if (result.success && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Signed in as ${result.email}. ${result.tabsWritten} tabs synced '
              '(${result.rowsWritten} rows).',
            ),
          ),
        );
      }
    } catch (e) {
      _showSheetsError('Google sign-in failed: $e');
    } finally {
      _setSheetsBusy(false);
    }
  }

  Future<void> _changeSheetsScope(SheetsScope scope) async {
    _setSheetsBusy(true);
    try {
      await _sheetsNotifier.selectScope(scope);
      final email = _sheetsSync.cachedEmail;
      final auto = email != null
          ? await _sheetsSync.isAutoSyncEnabled(scope, email: email)
          : false;
      final last = email != null
          ? await _sheetsSync.lastSync(scope, email: email)
          : null;
      if (!mounted) return;
      setState(() {
        _selectedSheetScope = scope;
        _sheetsAutoSync = auto;
        _sheetsLastSync = last;
        _sheetsError = null;
      });
    } catch (e) {
      _showSheetsError('Could not change scope: $e');
    } finally {
      _setSheetsBusy(false);
    }
  }

  Future<void> _toggleSheetsAutoSync(bool value) async {
    _setSheetsBusy(true);
    try {
      await _sheetsNotifier.setEnabled(value);
      if (mounted) setState(() => _sheetsAutoSync = value);
    } catch (e) {
      _showSheetsError('Could not update auto-sync: $e');
    } finally {
      _setSheetsBusy(false);
    }
  }

  Future<void> _syncSheetsNow(BuildContext context) async {
    _setSheetsBusy(true);
    try {
      final result = await _sheetsNotifier.syncNow(requireEnabled: false);
      if (!result.success) {
        _showSheetsError(result.error ?? 'Sync failed.');
        return;
      }
      final last = await _sheetsSync.lastSync(_selectedSheetScope);
      if (mounted) {
        setState(() {
          _sheetsLastSync = last;
          _sheetsError = null;
        });
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Synced ${result.tabsWritten} tabs / ${result.rowsWritten} rows '
              'to ${result.email}.',
            ),
          ),
        );
      }
    } catch (e) {
      _showSheetsError('Sync failed: $e');
    } finally {
      _setSheetsBusy(false);
    }
  }

  Future<void> _openSheetsSpreadsheet(BuildContext context) async {
    try {
      final url = await _sheetsSync.openSheetUrl(scope: _selectedSheetScope);
      if (url == null) {
        _showSheetsError(
            'No spreadsheet for this scope yet — tap "Sync now" first.');
        return;
      }
      await DataService.openUrl(url);
    } catch (e) {
      _showSheetsError('Could not open spreadsheet: $e');
    }
  }

  // Direct Google Sheets sync with OAuth (legacy one-time export)
  Future<void> _backupToGoogleSheetsDirect(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sync to Google Sheets'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.table_chart, size: 32, color: Colors.blue),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                      'This will create a Google Sheet with all your financial data and sync it to your Google account.'),
                ),
              ],
            ),
            SizedBox(height: 16),
            Text('Data included:',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700)),
            Text('• Incomes • Expenses • Investments'),
            Text('• Savings • Creditors & Debtors'),
            Text('• Budgets • Planning Notes'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.sync),
            label: const Text('Sync Now'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Syncing to Google Sheets...'),
          ],
        ),
      ),
    );

    try {
      // Generate a safe sheet title
      final timestamp = DateTime.now().toIso8601String().split('T').first;
      final safeTitle = 'VenturesBackup_$timestamp';

      final result = await GoogleSheetsService.exportToGoogleSheets(
        sheetTitle: safeTitle,
      );

      if (!context.mounted) return;
      Navigator.pop(context);

      if (result['success'] == true) {
        final url = result['spreadsheet_url'] as String;

        // Sanitize email for display
        final email = result['user_email'] as String;
        final sanitizedEmail = email.contains('@')
            ? '${email.split('@').first.substring(0, 3)}***@${email.split('@').last}'
            : '***@***.***';

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Sync Complete!'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.table_chart, size: 48, color: Colors.blue),
                const SizedBox(height: 16),
                Text('Synced to: $sanitizedEmail',
                    style: AppTextStyles.body(context)
                        .copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text('Your data is now in Google Sheets!'),
                const SizedBox(height: 16),
                Text('Open:',
                    style: AppTextStyles.body(context)
                        .copyWith(fontWeight: FontWeight.w700)),
                SelectableText(
                  url,
                  style:
                      AppTextStyles.label(context).copyWith(color: Colors.blue),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  DataService.openUrl(url);
                },
                icon: const Icon(Icons.open_in_new),
                label: const Text('Open Sheet'),
              ),
            ],
          ),
        );
      } else {
        final error = result['error'] as String;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sync failed: $error'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        SecureLogger.error('Google Sheets sync failed', error: e);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('An error occurred during sync. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Legacy method - now redirects to direct sync
  Future<void> _backupToGoogleSheets(BuildContext context) async {
    await _backupToGoogleSheetsDirect(context);
  }

  Future<void> _showBackupHistory(BuildContext context) async {
    // Refresh the registry first so newly-created backups show up.
    final backups = await BackupRegistry.detectBackups();

    if (!context.mounted) return;

    if (backups.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Backup History'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.history, size: 48, color: Colors.grey),
              SizedBox(height: 16),
              Text('No backups found yet.'),
              SizedBox(height: 8),
              Text(
                'Create a backup using the "Backup Data" option above.',
                style:
                    AppTextStyles.label(context).copyWith(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Backup History (${backups.length})'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: backups.length,
            itemBuilder: (context, index) {
              final backup = backups[index];
              return _BackupHistoryTile(
                backup: backup,
                onTap: () => _confirmRestore(context, backup),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRestore(
      BuildContext context, BackupManifest backup) async {
    Navigator.pop(context); // Close history dialog

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Backup?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Date: ${DateFormat('yyyy-MM-dd HH:mm').format(backup.createdAt)}'),
            Text('Type: ${backup.backupType.toUpperCase()}'),
            Text('Size: ${(backup.fileSize / 1024).toStringAsFixed(1)} KB'),
            if (backup.isAutoBackup)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'This is an automatic backup.',
                  style: AppTextStyles.label(context)
                      .copyWith(fontStyle: FontStyle.italic),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              'Warning: This will replace ALL existing data.',
              style: AppTextStyles.body(context)
                  .copyWith(color: Colors.red, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    if (!context.mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Restoring backup...'),
          ],
        ),
      ),
    );

    try {
      final success = await BackupService.restoreFromBackup(backup);
      if (!context.mounted) return;
      Navigator.pop(context); // close loading

      if (success) {
        // Refresh app state after restore.
        StateRefreshService().refreshAll(ref);
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Restore Successful'),
            content: const Text(
              'Your data has been restored. The app will now restart to apply changes.',
            ),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    SlideRightPageRoute(child: const OnboardingScreen()),
                    (route) => false,
                  );
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;
      Navigator.pop(context); // close loading
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Restore failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _backupData(BuildContext context) async {
    try {
      // Show loading dialog
      if (context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Text('Creating backup...'),
              ],
            ),
          ),
        );
      }

      final filePath = await DataService.backupData();

      // Extract just the filename for display
      final fileName = filePath.split('/').last;

      if (context.mounted) {
        // Close loading dialog
        Navigator.pop(context);

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Backup Successful'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Your data has been backed up successfully!'),
                const SizedBox(height: 12),
                Text(
                  'Backup file:',
                  style: AppTextStyles.body(context)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  fileName,
                  style: AppTextStyles.label(context).copyWith(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                const Icon(Icons.cloud_upload, size: 48, color: Colors.blue),
                const SizedBox(height: 8),
                Text(
                  'Share your backup to save it:',
                  style: AppTextStyles.body(context)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  '• Google Drive\n• Dropbox\n• Email to yourself\n• Other cloud storage',
                  style: AppTextStyles.label(context),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  try {
                    await DataService.shareBackupFile(filePath);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Share failed: $e')),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.share),
                label: const Text('Share Backup'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        // Close loading dialog if open
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
      }
    }
  }

  Future<void> _restoreData(BuildContext context) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restore Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.folder_open, size: 48, color: Colors.blue),
            const SizedBox(height: AppTheme.spaceMd),
            Text(
              'Select a backup file to restore your data.',
              style: AppTextStyles.body(context),
            ),
            SizedBox(height: 12),
            Text(
              'Warning: This will replace all existing data.',
              style: AppTextStyles.body(context)
                  .copyWith(color: Colors.red, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 8),
            Text(
              'You will need to set up your PIN again after restore.',
              style: AppTextStyles.label(context)
                  .copyWith(fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Select Backup File'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show loading dialog
    if (context.mounted) {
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
    }

    try {
      final result = await DataService.pickAndRestoreData();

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
                  const Icon(Icons.check_circle, size: 48, color: Colors.green),
                  const SizedBox(height: 16),
                  Text('Backup from: ${result['backup_date']}'),
                  const SizedBox(height: 12),
                  Text('Restored:',
                      style: AppTextStyles.body(context)
                          .copyWith(fontWeight: FontWeight.w700)),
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
                  Text(
                    'Note: You will need to set up your PIN again for security.',
                    style: AppTextStyles.label(context)
                        .copyWith(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                    // Restart app to apply changes
                    Navigator.of(context).pushAndRemoveUntil(
                      SlideRightPageRoute(child: const OnboardingScreen()),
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
          await db.delete(db.transactionSplits).go();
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
            SlideRightPageRoute(child: const OnboardingScreen()),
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
            children: [
              Text(
                'Ventures - Personal Finance Tracker',
                style: AppTextStyles.sectionTitle(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                'Last Updated: December 2024',
                style:
                    AppTextStyles.label(context).copyWith(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              Text(
                '1. Data Storage',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'Ventures is a locally-installed application that stores all your personal and financial data locally on your device. Your data never leaves your device unless you explicitly choose to export or backup it.',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '2. Data We Collect',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'The app collects and stores the following information locally on your device:',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text('• Personal Finance Data:',
                  style: AppTextStyles.body(context)
                      .copyWith(fontWeight: FontWeight.w700)),
              Text('  - Income transactions and sources',
                  style: AppTextStyles.body(context)),
              Text('  - Expense records and categories',
                  style: AppTextStyles.body(context)),
              Text('  - Investment and savings account details',
                  style: AppTextStyles.body(context)),
              Text('  - Creditor and debtor information',
                  style: AppTextStyles.body(context)),
              Text('  - Budget targets and planning notes',
                  style: AppTextStyles.body(context)),
              const SizedBox(height: AppTheme.spaceSm),
              Text('• Security Data:',
                  style: AppTextStyles.body(context)
                      .copyWith(fontWeight: FontWeight.w700)),
              Text('  - PIN code for app lock (encrypted with AES-256)',
                  style: AppTextStyles.body(context)),
              Text('  - App preferences (theme, currency)',
                  style: AppTextStyles.body(context)),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '3. PIN Security',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'Your PIN code is encrypted using AES-256 encryption and stored securely on your device using Flutter Secure Storage. The PIN is never transmitted over any network or stored on any external servers.',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '4. Data Backup & Export',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'You can choose to export your data as CSV, Excel, or PDF files or create backup files. These files are stored locally on your device. It is your responsibility to handle these files securely if you choose to share or store them elsewhere (cloud storage, email, etc.).',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '5. No Online Accounts',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'Ventures does not require you to create an online account. No user data is collected, transmitted, or stored on any external servers. All functionality works completely offline.',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '6. Permissions',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text('The app may request the following permissions:',
                  style: AppTextStyles.body(context)),
              Text('  • Storage: To save export/backup files to your device',
                  style: AppTextStyles.body(context)),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '7. Children\'s Privacy',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'This app is not intended for use by children under the age of 13. We do not knowingly collect any data from children.',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '8. Data Retention & Deletion',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'You can delete all your data at any time through the "Clear All Data" option in Settings. This will permanently remove all transactions, accounts, PIN, and preferences from your device.',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '9. Third-Party Services',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'This app does not integrate with any third-party services that collect your data. Any links to external websites (such as GitHub) are provided for convenience and are not covered by this privacy policy.',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '10. Changes to This Policy',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'We may update this privacy policy from time to time. Any changes will be reflected in this section of the app.',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                '11. Contact Us',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'If you have questions about this privacy policy or how your data is handled, please visit our GitHub repository: https://github.com/sfowooza',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: 20),
              Text(
                'By using Ventures, you agree to this privacy policy and the handling of your data as described above.',
                style: AppTextStyles.label(context)
                    .copyWith(fontStyle: FontStyle.italic),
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

/// A single row in the backup history dialog.
class _BackupHistoryTile extends StatelessWidget {
  final BackupManifest backup;
  final VoidCallback onTap;

  const _BackupHistoryTile({required this.backup, required this.onTap});

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(backup.createdAt);
    final typeIcon = backup.backupType == 'sqlite' ? Icons.storage : Icons.code;

    return ListTile(
      leading: Icon(typeIcon, color: theme.colorScheme.primary),
      title: Row(
        children: [
          Text(dateStr),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: backup.isAutoBackup
                  ? Colors.orange.withValues(alpha: 0.15)
                  : Colors.blue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              backup.isAutoBackup ? 'AUTO' : 'MANUAL',
              style: AppTextStyles.labelSmall(context).copyWith(
                fontWeight: FontWeight.w700,
                color: backup.isAutoBackup ? Colors.orange : Colors.blue,
              ),
            ),
          ),
        ],
      ),
      subtitle: Text(
        '${backup.backupType.toUpperCase()} • ${_formatSize(backup.fileSize)}'
        '${backup.recordCounts.isNotEmpty ? " • ${backup.recordCounts.length} tables" : ""}',
        style: AppTextStyles.label(context),
      ),
      trailing: const Icon(Icons.restore, size: 20),
      onTap: onTap,
    );
  }
}

/// Owns every TextEditingController for the lifetime of the dialog route.
/// Disposing controllers from the parent while the route animated out caused
/// a debug red screen; here dispose() runs only after the route is gone, and
/// no controller is read after an await on an unmounted route.
class _ExchangeRatesDialog extends StatefulWidget {
  final Map<String, double> rates;
  final Map<String, DateTime> timestamps;

  const _ExchangeRatesDialog({
    required this.rates,
    required this.timestamps,
  });

  @override
  State<_ExchangeRatesDialog> createState() => _ExchangeRatesDialogState();
}

class _ExchangeRatesDialogState extends State<_ExchangeRatesDialog> {
  late final Map<String, double> _editingRates;
  late final Map<String, TextEditingController> _controllers;
  late final TextEditingController _addRateController;
  String? _selectedNewCode;

  @override
  void initState() {
    super.initState();
    _editingRates = <String, double>{...widget.rates};
    _controllers = <String, TextEditingController>{
      for (final entry in _editingRates.entries)
        entry.key: TextEditingController(text: entry.value.toStringAsFixed(2)),
    };
    _addRateController = TextEditingController();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _addRateController.dispose();
    super.dispose();
  }

  List<String> get _availableCodes => CurrencyFormatter.selectableCurrencyCodes
      .where((code) => code != baseCurrencyCode)
      .toList();

  Future<void> _save() async {
    // Parse everything before awaiting: no controller is touched after an
    // async gap that may have popped and disposed this route.
    final parsed = <String, double>{};
    for (final entry in _controllers.entries) {
      if (entry.key == baseCurrencyCode) continue;
      final rate = double.tryParse(entry.value.text.replaceAll(',', ''));
      if (rate == null || rate <= 0) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Invalid rate for ${entry.key}')),
          );
        }
        return;
      }
      parsed[entry.key] = rate;
    }

    for (final entry in parsed.entries) {
      await ExchangeRateService.instance.setRate(entry.key, entry.value);
      if (!mounted) return;
    }
    if (!mounted) return;
    Navigator.pop(context, parsed.length);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Exchange Rates'),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'How many UGX equal one unit of the currency. '
                'UGX is always 1.',
              ),
              const SizedBox(height: 12),
              for (final entry in _editingRates.entries) ...[
                Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        entry.key,
                        style: AppTextStyles.body(context)
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _controllers[entry.key],
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: '${entry.key} → UGX',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.timestamps[entry.key] != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 60, top: 2),
                    child: Text(
                      'Updated ${DateFormat('dd MMM yyyy HH:mm').format(widget.timestamps[entry.key]!)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 10),
              ],
              const Divider(),
              const Text('Add another currency'),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedNewCode,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Currency',
                  border: OutlineInputBorder(),
                ),
                items: _availableCodes
                    .where((code) => !_editingRates.containsKey(code))
                    .map((code) => DropdownMenuItem<String>(
                          value: code,
                          child: Text(code),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _selectedNewCode = value),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _addRateController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'UGX rate',
                  border: OutlineInputBorder(),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    final code = _selectedNewCode;
                    final rate = double.tryParse(_addRateController.text);
                    if (code == null || rate == null || rate <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content:
                              Text('Choose a code and enter a positive rate'),
                        ),
                      );
                      return;
                    }
                    setState(() {
                      _editingRates[code] = rate;
                      _controllers[code] =
                          TextEditingController(text: rate.toStringAsFixed(2));
                      _selectedNewCode = null;
                      _addRateController.clear();
                    });
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
