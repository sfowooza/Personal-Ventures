import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import '../../../../services/odoo/odoo_service.dart';
import '../../../../services/odoo/real_time_sync_service.dart';
import '../../../../utils/secure_logger.dart';

class OdooLoginScreen extends ConsumerStatefulWidget {
  const OdooLoginScreen({super.key});

  @override
  ConsumerState<OdooLoginScreen> createState() => _OdooLoginScreenState();
}

class _OdooLoginScreenState extends ConsumerState<OdooLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();
  final _dbController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _isSyncing = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _loadStoredConfig();
  }

  Future<void> _loadStoredConfig() async {
    final odoo = OdooService.instance;
    await odoo.initialize();
    if (odoo.baseUrl != null) {
      _urlController.text = odoo.baseUrl!;
    }
    if (odoo.database != null) {
      _dbController.text = odoo.database!;
    }
    if (odoo.username != null) {
      _usernameController.text = odoo.username!;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _urlController.dispose();
    _dbController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });

    try {
      final odoo = OdooService.instance;
      await odoo.configure(
        url: _urlController.text.trim(),
        database: _dbController.text.trim(),
      );

      final success = await odoo.login(
        username: _usernameController.text.trim(),
        passwordOrApiKey: _passwordController.text.trim(),
      );

      if (success) {
        // Start real-time sync polling after successful login
        RealTimeSyncService.instance.start();
        if (mounted) {
          setState(() {
            _statusMessage = 'Connected to Odoo successfully!';
          });
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Successfully connected to Odoo!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          setState(() {
            _statusMessage = 'Login failed. Check your credentials.';
          });
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Odoo login failed. Check credentials.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      SecureLogger.error('Odoo login error', error: e);
      if (mounted) {
        setState(() {
          _statusMessage = 'Error: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    RealTimeSyncService.instance.stop();
    await OdooService.instance.logout();
    if (mounted) {
      setState(() {
        _passwordController.clear();
        _statusMessage = 'Disconnected from Odoo.';
      });
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Disconnected from Odoo.')),
      );
    }
  }

  Future<void> _syncNow() async {
    setState(() {
      _isSyncing = true;
      _statusMessage = 'Syncing...';
    });

    try {
      // Use full sync for manual sync button (push + pull all)
      final result = await OdooService.instance.fullSync();

      if (result['success'] == true) {
        final pushed = result['pushed'] as Map<String, int>;
        final pulled = result['pulled'] as Map<String, int>;
        final totalPushed = pushed.values.fold(0, (a, b) => a + b);
        final totalPulled = pulled.values.fold(0, (a, b) => a + b);

        if (mounted) {
          setState(() {
            _statusMessage = 'Sync complete!\nPushed: $totalPushed records\nPulled: $totalPulled records';
          });
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Sync complete! Pushed $totalPushed, Pulled $totalPulled records.'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          setState(() {
            _statusMessage = 'Sync failed: ${result['error']}';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _statusMessage = 'Sync error: $e';
        });
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final odoo = OdooService.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Odoo Cloud Sync'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.surface,
              theme.colorScheme.surfaceContainerLowest,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            Icon(
              Icons.cloud_outlined,
              size: 64,
              color: theme.colorScheme.primary,
            )
                .animate()
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 16),
            Text(
              'Odoo 18 Integration',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            )
                .animate(delay: 100.ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 8),
            Text(
              'Connect your Odoo account to sync financial data bidirectionally.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            )
                .animate(delay: 200.ms)
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 32),

            if (odoo.isAuthenticated) ...[
              _buildConnectedCard(theme),
              const SizedBox(height: 24),
              _buildSyncCard(theme),
            ] else
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _urlController,
                      decoration: const InputDecoration(
                        labelText: 'Odoo URL',
                        hintText: 'https://your-instance.odoo.com',
                        prefixIcon: Icon(Icons.link),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter Odoo URL';
                        }
                        if (!value.startsWith('http')) {
                          return 'URL must start with http:// or https://';
                        }
                        return null;
                      },
                    )
                        .animate(delay: 300.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _dbController,
                      decoration: const InputDecoration(
                        labelText: 'Database Name',
                        hintText: 'your_database',
                        prefixIcon: Icon(Icons.storage),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter database name';
                        }
                        return null;
                      },
                    )
                        .animate(delay: 400.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _usernameController,
                      decoration: const InputDecoration(
                        labelText: 'Username / Email',
                        hintText: 'admin@your-instance.odoo.com',
                        prefixIcon: Icon(Icons.person),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter username';
                        }
                        return null;
                      },
                    )
                        .animate(delay: 500.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Password or API Key',
                        hintText: 'Enter your password or API key',
                        prefixIcon: const Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter password or API key';
                        }
                        return null;
                      },
                    )
                        .animate(delay: 600.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: _isLoading ? null : _login,
                        icon: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.login),
                        label: Text(_isLoading ? 'Connecting...' : 'Connect to Odoo'),
                      ),
                    )
                        .animate(delay: 700.ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve),
                  ],
                ),
              ),

            if (_statusMessage != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _statusMessage!,
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              )
                  .animate()
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            ],
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildConnectedCard(ThemeData theme) {
    final odoo = OdooService.instance;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green.shade600),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Connected',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${odoo.username} @ ${odoo.database}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout, size: 18),
                  label: const Text('Disconnect'),
                ),
              ],
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve);
  }

  Widget _buildSyncCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Data Synchronization',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Sync your incomes, expenses, investments, savings, creditors, and debtors between this device and Odoo.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: _isSyncing ? null : _syncNow,
                icon: _isSyncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync),
                label: Text(_isSyncing ? 'Syncing...' : 'Sync Now'),
              ),
            ),
          ],
        ),
      ),
    )
        .animate(delay: 100.ms)
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve);
  }
}
