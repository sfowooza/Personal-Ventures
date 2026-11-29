import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' as drift;
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/constants/category_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/animations/animation_utils.dart';
import '../widgets/add_note_sheet.dart';
import '../../../../core/state/state_refresh_service.dart';

class PlanningNotesScreen extends ConsumerStatefulWidget {
  const PlanningNotesScreen({super.key});

  @override
  ConsumerState<PlanningNotesScreen> createState() =>
      _PlanningNotesScreenState();
}

class _PlanningNotesScreenState extends ConsumerState<PlanningNotesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'All';
  final Set<String> _categories = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final db = DriftService.instance;
    final reduceMotion = useReducedMotion(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Planning Notes'),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.sort),
            onPressed: () => _showSortDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
              vertical: AppTheme.spaceSm,
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search notes...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
              ),
              onChanged: (value) => setState(() {}),
            ),
          ),

          // Categories Chips
          StreamBuilder(
            stream: db.select(db.planningNotes).watch(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();

              final notes = snapshot.data!;
              _categories.clear();
              _categories.add('All');
              for (final note in notes) {
                if (note.category != null && note.category!.isNotEmpty) {
                  _categories.add(note.category!);
                }
              }

              return SizedBox(
                height: 50,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final category = _categories.elementAt(index);
                    final isSelected = _selectedCategory == category;
                    final chipColor = CategoryColors.stableColorFor(category);

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: FilterChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() => _selectedCategory = category);
                        },
                        selectedColor: chipColor.withOpacity(0.2),
                        checkmarkColor: chipColor,
                      ),
                    );
                  },
                ),
              );
            },
          ),

          const SizedBox(height: 8),

          // Notes List
          Expanded(
            child: StreamBuilder(
              stream: (db.select(db.planningNotes)
                    ..orderBy([(n) => drift.OrderingTerm.desc(n.updatedAt)]))
                  .watch(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var notes = snapshot.data! as List<PlanningNoteData>;

                // Filter by search and category
                final searchLower = _searchController.text.toLowerCase();
                if (searchLower.isNotEmpty || _selectedCategory != 'All') {
                  notes = notes.where((note) {
                    final matchesSearch = searchLower.isEmpty ||
                        note.title.toLowerCase().contains(searchLower) ||
                        (note.content?.toLowerCase().contains(searchLower) ??
                            false);
                    final matchesCategory = _selectedCategory == 'All' ||
                        note.category == _selectedCategory;
                    return matchesSearch && matchesCategory;
                  }).toList();
                }

                if (notes.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppTheme.screenPadding),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusLg),
                            ),
                            child: Icon(
                              Icons.note_outlined,
                              size: 34,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: AppTheme.spaceXl),
                          Text(
                            _searchController.text.isNotEmpty ||
                                    _selectedCategory != 'All'
                                ? 'No notes found'
                                : 'No planning notes yet',
                            style: AppTextStyles.headline(context),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppTheme.spaceSm),
                          if (_searchController.text.isEmpty &&
                              _selectedCategory == 'All')
                            Text(
                              'Tap + to create your first note',
                              style: AppTextStyles.body(context).copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                        ],
                      ),
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(AppTheme.screenPadding),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.8,
                    crossAxisSpacing: AppTheme.spaceMd,
                    mainAxisSpacing: AppTheme.spaceMd,
                  ),
                  itemCount: notes.length,
                  itemBuilder: (context, index) {
                    final note = notes[index];
                    final card = _NoteCard(note: note);
                    if (reduceMotion) return card;
                    return card
                        .animate(delay: (index * 80).ms)
                        .fadeIn(duration: AppTheme.normalAnimation)
                        .slideX(
                            begin: -0.2,
                            end: 0,
                            duration: AppTheme.normalAnimation,
                            curve: AppTheme.easeOutCurve);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: () {
        final fab = FloatingActionButton.extended(
          onPressed: () => _showAddNoteSheet(context),
          icon: const Icon(Icons.add),
          label: const Text('Add Note'),
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          elevation: AppTheme.elevationLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          ),
        );
        if (reduceMotion) return fab;
        return fab.animate().fadeIn(duration: AppTheme.normalAnimation).scale(
              begin: const Offset(0.8, 0.8),
              end: const Offset(1.0, 1.0),
              curve: AppTheme.easeOutCurve,
              duration: AppTheme.normalAnimation,
            );
      }(),
    );
  }

  void _showSortDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sort Notes'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.access_time),
              title: const Text('Recently Updated'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.title),
              title: const Text('Alphabetical'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.category),
              title: const Text('By Category'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddNoteSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddNoteSheet(),
    );
  }
}

class _NoteCard extends ConsumerWidget {
  final PlanningNoteData note;

  const _NoteCard({required this.note});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // Get color for category
    final categoryColor = (note.category != null && note.category!.isNotEmpty)
        ? CategoryColors.stableColorFor(note.category!)
        : null;

    return GestureDetector(
      onTap: () => _showNoteDetails(context),
      onLongPress: () => _showOptions(context, ref),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(
            color: categoryColor?.withOpacity(0.3) ??
                theme.colorScheme.outlineVariant.withOpacity(0.3),
          ),
          boxShadow: AppTheme.shadowSubtle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category tag
              if (note.category != null && note.category!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceSm,
                    vertical: AppTheme.spaceXs,
                  ),
                  decoration: BoxDecoration(
                    color: categoryColor?.withOpacity(0.1) ??
                        theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppTheme.radiusXs),
                  ),
                  child: Text(
                    note.category!,
                    style: AppTextStyles.label(context).copyWith(
                      color: categoryColor ?? theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

              const SizedBox(height: AppTheme.spaceSm),

              // Title
              Text(
                note.title,
                style: AppTextStyles.sectionTitle(context),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              const SizedBox(height: AppTheme.spaceSm),

              // Content preview
              if (note.content != null && note.content!.isNotEmpty)
                Expanded(
                  child: Text(
                    _stripMarkdown(note.content!),
                    style: AppTextStyles.label(context).copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),

              const SizedBox(height: AppTheme.spaceSm),

              // Date
              Row(
                children: [
                  Icon(
                    Icons.access_time,
                    size: 12,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppTheme.spaceXs),
                  Text(
                    _formatDate(note.updatedAt),
                    style: AppTextStyles.label(context).copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _stripMarkdown(String content) {
    // Simple markdown stripping for preview
    return content
        .replaceAll(RegExp(r'#{1,6}\s'), '')
        .replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1')
        .replaceAll(RegExp(r'\*([^*]+)\*'), r'$1')
        .replaceAll(RegExp(r'__([^_]+)__'), r'$1')
        .replaceAll(RegExp(r'_([^_]+)_'), r'$1')
        .replaceAll(RegExp(r'\[([^\]]+)\]\([^)]+\)'), r'$1')
        .replaceAll('\n', ' ');
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d, yyyy').format(date);
    }
  }

  void _showNoteDetails(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _NoteDetailsSheet(note: note),
    );
  }

  void _showOptions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit Note'),
              onTap: () {
                Navigator.pop(context);
                _editNote(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Share'),
              onTap: () {
                Navigator.pop(context);
                // Share functionality
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Delete', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _deleteNote(context, ref);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _editNote(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AddNoteSheet(note: note),
    );
  }

  void _deleteNote(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Note'),
        content: const Text('Are you sure you want to delete this note?'),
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final db = DriftService.instance;
      await (db.delete(db.planningNotes)
            ..where((tbl) => tbl.id.equals(note.id)))
          .go();

      await ref.read(stateRefreshServiceProvider).refreshAll(ref);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Note deleted')),
        );
      }
    }
  }
}

class _NoteDetailsSheet extends StatelessWidget {
  final PlanningNoteData note;

  const _NoteDetailsSheet({required this.note});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoryColor = (note.category != null && note.category!.isNotEmpty)
        ? CategoryColors.stableColorFor(note.category!)
        : null;

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLg),
        ),
      ),
      child: Column(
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

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (note.category != null && note.category!.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.spaceMd,
                            vertical: AppTheme.spaceXs,
                          ),
                          decoration: BoxDecoration(
                            color: categoryColor?.withOpacity(0.1) ??
                                theme.colorScheme.primaryContainer,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusXs),
                          ),
                          child: Text(
                            note.category!,
                            style: AppTextStyles.label(context).copyWith(
                              color: categoryColor ?? theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      const SizedBox(height: AppTheme.spaceMd),
                      Text(
                        note.title,
                        style: AppTextStyles.headline(context),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          const Divider(),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (note.content != null && note.content!.isNotEmpty) ...[
                    _MarkdownContent(content: note.content!),
                  ],
                ],
              ),
            ),
          ),

          // Footer
          Padding(
            padding: const EdgeInsets.all(AppTheme.screenPadding),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTheme.spaceMd,
              runSpacing: AppTheme.spaceXs,
              children: [
                Text(
                  'Created: ${DateFormat('MMM d, yyyy').format(note.createdAt)}',
                  style: AppTextStyles.label(context).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Updated: ${DateFormat('MMM d, yyyy').format(note.updatedAt)}',
                  style: AppTextStyles.label(context).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MarkdownContent extends StatelessWidget {
  final String content;

  const _MarkdownContent({required this.content});

  @override
  Widget build(BuildContext context) {
    final lines = content.split('\n');
    final widgets = <Widget>[];

    for (var line in lines) {
      if (line.trim().isEmpty) {
        widgets.add(const SizedBox(height: 8));
        continue;
      }

      // Headers
      if (line.startsWith('######')) {
        widgets.add(Text(
          line.substring(7),
          style: AppTextStyles.label(context),
        ));
      } else if (line.startsWith('#####')) {
        widgets.add(Text(
          line.substring(6),
          style: AppTextStyles.label(context)
              .copyWith(fontWeight: FontWeight.w700),
        ));
      } else if (line.startsWith('####')) {
        widgets.add(Text(
          line.substring(5),
          style: AppTextStyles.body(context),
        ));
      } else if (line.startsWith('###')) {
        widgets.add(Text(
          line.substring(4),
          style:
              AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w700),
        ));
      } else if (line.startsWith('##')) {
        widgets.add(Text(
          line.substring(3),
          style: AppTextStyles.sectionTitle(context),
        ));
      } else if (line.startsWith('#')) {
        widgets.add(Text(
          line.substring(2),
          style: AppTextStyles.headline(context),
        ));
      }
      // Bold
      else if (line.contains('**')) {
        final boldRegex = RegExp(r'\*\*([^*]+)\*\*');
        final spans = <TextSpan>[];
        int lastIndex = 0;
        for (final match in boldRegex.allMatches(line)) {
          if (match.start > lastIndex) {
            spans.add(TextSpan(text: line.substring(lastIndex, match.start)));
          }
          spans.add(TextSpan(
            text: match.group(1),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ));
          lastIndex = match.end;
        }
        if (lastIndex < line.length) {
          spans.add(TextSpan(text: line.substring(lastIndex)));
        }
        widgets.add(Text.rich(
          TextSpan(children: spans, style: AppTextStyles.body(context)),
        ));
      }
      // List items
      else if (line.trim().startsWith('- ') || line.trim().startsWith('* ')) {
        widgets.add(Padding(
          padding: const EdgeInsets.only(left: AppTheme.spaceMd),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('• ', style: AppTextStyles.body(context)),
              Expanded(
                child: Text(
                  line.trim().substring(2),
                  style: AppTextStyles.body(context),
                ),
              ),
            ],
          ),
        ));
      }
      // Regular text
      else {
        widgets.add(Text(
          line,
          style: AppTextStyles.body(context),
        ));
      }
      widgets.add(const SizedBox(height: 8));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }
}
