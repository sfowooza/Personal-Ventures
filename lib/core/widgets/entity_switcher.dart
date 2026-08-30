import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/state/entity_context_provider.dart';
import '../../../services/database/drift_service.dart';
import '../../../features/businesses/presentation/screens/businesses_screen.dart';
import '../../../core/theme/page_routes.dart';

/// A dropdown-style widget that lets users switch between Personal and Business entities
class EntitySwitcher extends ConsumerWidget {
  final bool showInAppBar;

  const EntitySwitcher({super.key, this.showInAppBar = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entityId = ref.watch(entityContextProvider);
    final businessesAsync = ref.watch(businessesListProvider);
    final theme = Theme.of(context);

    return businessesAsync.when(
      data: (businesses) {
        final hasBusinesses = businesses.isNotEmpty;

        if (showInAppBar) {
          return TextButton.icon(
            onPressed: () => _showSwitcherSheet(context, ref, businesses),
            icon: Icon(
              entityId == null ? Icons.person : Icons.business,
              size: 18,
              color: theme.colorScheme.onSurface,
            ),
            label: Text(
              entityId == null
                  ? 'Personal'
                  : businesses
                      .where((b) => b.id == entityId)
                      .map((b) => b.name)
                      .firstOrNull ?? 'Business',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          );
        }

        return InkWell(
          onTap: () => _showSwitcherSheet(context, ref, businesses),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: entityId == null
                  ? theme.colorScheme.primaryContainer.withOpacity(0.3)
                  : theme.colorScheme.primaryContainer.withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: entityId == null
                    ? theme.colorScheme.primary.withOpacity(0.3)
                    : theme.colorScheme.primary.withOpacity(0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  entityId == null ? Icons.person : Icons.business,
                  size: 18,
                  color: entityId == null
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  entityId == null
                      ? 'Personal'
                      : businesses
                          .where((b) => b.id == entityId)
                          .map((b) => b.name)
                          .firstOrNull ?? 'Business',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: entityId == null
                        ? theme.colorScheme.primary
                        : theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_drop_down,
                  size: 20,
                  color: entityId == null
                      ? theme.colorScheme.primary
                      : theme.colorScheme.primary,
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  void _showSwitcherSheet(
    BuildContext context,
    WidgetRef ref,
    List<BusinessData> businesses,
  ) {
    final theme = Theme.of(context);
    final entityId = ref.read(entityContextProvider);

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Text(
                      'Switch Context',
                      style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              // Personal option
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.person,
                    color: theme.colorScheme.primary,
                  ),
                ),
                title: const Text(
                  'Personal',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: const Text('Personal finances'),
                trailing: entityId == null
                    ? Icon(Icons.check, color: theme.colorScheme.primary)
                    : null,
                onTap: () {
                  ref.read(entityContextProvider.notifier).switchToPersonal();
                  Navigator.pop(context);
                },
              ),
              const Divider(height: 1),
              // Business options
              ...businesses.map((business) {
                final isActive = entityId == business.id;
                return ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.business,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    business.name,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${business.type} - ${business.status}',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: isActive
                      ? Icon(Icons.check, color: theme.colorScheme.primary)
                      : null,
                  onTap: () {
                    ref
                        .read(entityContextProvider.notifier)
                        .switchToBusiness(business.id);
                    Navigator.pop(context);
                  },
                );
              }),
              const Divider(height: 1),
              // Add new business
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.add,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                title: const Text('Add New Business'),
                subtitle: const Text('Create a new business entity'),
                onTap: () {
                  Navigator.pop(context);
                  NavigatorExtension.pushSlideRight(
                    context,
                    const BusinessesScreen(),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}
