import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../features/journal/journal_provider.dart';
import '../../shared/models/app_models.dart';

class JournalHistoryScreen extends ConsumerStatefulWidget {
  const JournalHistoryScreen({super.key});

  @override
  ConsumerState<JournalHistoryScreen> createState() => _JournalHistoryScreenState();
}

class _JournalHistoryScreenState extends ConsumerState<JournalHistoryScreen> {
  String _selectedFilter = 'all'; // 'all', 'shared', 'private'

  @override
  Widget build(BuildContext context) {
    final historyState = ref.watch(journalHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'سجل اليوميات السابقة',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: historyState.when(
        data: (entries) {
          // Apply privacy filter
          final filteredEntries = entries.where((entry) {
            if (_selectedFilter == 'shared') {
              return entry.shareWithDoctor == true;
            } else if (_selectedFilter == 'private') {
              return entry.shareWithDoctor == false;
            }
            return true;
          }).toList();

          if (filteredEntries.isEmpty) {
            return Column(
              children: [
                _buildFilterBar(),
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          '🔍',
                          style: TextStyle(fontSize: 64),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _selectedFilter == 'all'
                              ? 'لا توجد يوميات سابقة مسجلة بعد.'
                              : (_selectedFilter == 'shared'
                                  ? 'لا توجد يوميات مشتركة مع الطبيب.'
                                  : 'لا توجد يوميات خاصة.'),
                          style: const TextStyle(
                            fontSize: 16,
                            color: AppColors.outline,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (_selectedFilter == 'all')
                          Text(
                            'اكتب مشاعرك وأفكارك اليوم لتبدأ رحلتك.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }

          return Column(
            children: [
              _buildFilterBar(),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                  itemCount: filteredEntries.length,
                  itemBuilder: (context, index) {
                    final entry = filteredEntries[index];
                    return _buildHistoryCard(context, entry, index);
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                '⚠️',
                style: TextStyle(fontSize: 48),
              ),
              const SizedBox(height: 16),
              const Text(
                'حدث خطأ أثناء تحميل سجل اليوميات',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.error,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => ref.read(journalHistoryProvider.notifier).fetchHistory(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
      padding: const EdgeInsets.all(4.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.outline.withValues(alpha: 0.08),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          _buildFilterTab('all', 'الكل', Icons.format_list_bulleted_rounded),
          _buildFilterTab('shared', 'مسموح للطبيب', Icons.medical_services_outlined),
          _buildFilterTab('private', 'يوميات خاصة', Icons.lock_outline_rounded),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String filterType, String title, IconData icon) {
    final isSelected = _selectedFilter == filterType;
    final activeColor = filterType == 'shared'
        ? AppColors.secondary
        : (filterType == 'private' ? AppColors.error : AppColors.primary);

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = filterType;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 10.0),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: activeColor.withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    )
                  ]
                : [],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: isSelected ? Colors.white : AppColors.outline,
              ),
              const SizedBox(width: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryCard(BuildContext context, JournalEntryModel entry, int index) {
    final dateStr = entry.entryDate ?? entry.createdAt?.split('T').first ?? '';
    final preview = entry.content.length > 150
        ? '${entry.content.substring(0, 150)}...'
        : entry.content;

    // Alternate theme colors based on the card index for a vibrant, clinical look
    final colorIndex = index % 3;
    final Color themeColor;
    final Color cardBgColor;
    final Color badgeBgColor;
    final IconData iconData;

    if (colorIndex == 0) {
      themeColor = AppColors.primary;
      cardBgColor = AppColors.primary.withValues(alpha: 0.05);
      badgeBgColor = AppColors.primary.withValues(alpha: 0.12);
      iconData = Icons.psychology_rounded;
    } else if (colorIndex == 1) {
      themeColor = AppColors.secondary;
      cardBgColor = AppColors.secondary.withValues(alpha: 0.05);
      badgeBgColor = AppColors.secondary.withValues(alpha: 0.12);
      iconData = Icons.favorite_rounded;
    } else {
      themeColor = AppColors.tertiary;
      cardBgColor = AppColors.tertiary.withValues(alpha: 0.05);
      badgeBgColor = AppColors.tertiary.withValues(alpha: 0.12);
      iconData = Icons.spa_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: themeColor.withValues(alpha: 0.15),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: themeColor.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: () => _showEntryDetailsDialog(context, entry, dateStr, themeColor, badgeBgColor, iconData),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Accent side bar (placed at start - right in RTL, left in LTR)
                Container(
                  width: 6,
                  color: themeColor,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Wrap(
                              spacing: 8.0,
                              runSpacing: 4.0,
                              children: [
                                // Date Badge
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: badgeBgColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.calendar_today_rounded,
                                        size: 11,
                                        color: themeColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        dateStr,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: themeColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Sharing Status Badge
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: entry.shareWithDoctor
                                        ? AppColors.secondary.withValues(alpha: 0.1)
                                        : AppColors.error.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        entry.shareWithDoctor
                                            ? Icons.medical_services_outlined
                                            : Icons.lock_outline_rounded,
                                        size: 11,
                                        color: entry.shareWithDoctor
                                            ? AppColors.secondary
                                            : AppColors.error,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        entry.shareWithDoctor ? 'مسموح للطبيب' : 'خاصة',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: entry.shareWithDoctor
                                              ? AppColors.secondary
                                              : AppColors.error,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Icon(
                              iconData,
                              color: themeColor.withValues(alpha: 0.6),
                              size: 22,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          preview,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.6,
                            color: AppColors.onSurface.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.right,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Text(
                              'اقرأ المزيد',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: themeColor,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 12,
                              color: themeColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEntryDetailsDialog(
    BuildContext context,
    JournalEntryModel entry,
    String dateStr,
    Color themeColor,
    Color badgeBgColor,
    IconData iconData,
  ) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: themeColor.withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.outline),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: badgeBgColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          iconData,
                          size: 16,
                          color: themeColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'يومية: $dateStr',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: themeColor,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              // sharing status banner inside dialog
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: entry.shareWithDoctor
                          ? AppColors.secondary.withValues(alpha: 0.08)
                          : AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          entry.shareWithDoctor
                              ? Icons.medical_services_outlined
                              : Icons.lock_outline_rounded,
                          size: 12,
                          color: entry.shareWithDoctor
                              ? AppColors.secondary
                              : AppColors.error,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          entry.shareWithDoctor
                              ? 'هذه اليومية مشتركة ومتاحة لطبيبك المعالج'
                              : 'هذه اليومية خاصة تماماً ومخفية عن طبيبك المعالج',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: entry.shareWithDoctor
                                ? AppColors.secondary
                                : AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    entry.content,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.6,
                      color: AppColors.onSurface,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'إغلاق',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
