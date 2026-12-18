
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../services/audit_log_store.dart';

class AuditLogsScreen extends StatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  State<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends State<AuditLogsScreen> {
  final TextEditingController searchController =
      TextEditingController();

  String selectedAction = 'All Actions';
  String selectedActivityView = 'total';

  List<AuditLogEntry> get auditLogs =>
      AuditLogStore.logs.value;

  List<String> get actionFilters {
    final actions = auditLogs
        .map((log) => log.action)
        .toSet()
        .toList()
      ..sort();

    return ['All Actions', ...actions];
  }

  int get totalActivities => auditLogs.length;

  int get todaysActivities {
    final now = DateTime.now();

    return auditLogs.where((log) {
      return DateUtils.isSameDay(log.timestamp, now);
    }).length;
  }

  List<AuditLogEntry> get filteredLogs {
    final query = searchController.text.trim().toLowerCase();
    final now = DateTime.now();

    return auditLogs.where((log) {
      final matchesToday = selectedActivityView == 'total' ||
          DateUtils.isSameDay(log.timestamp, now);

      final matchesAction = selectedAction == 'All Actions' ||
          log.action == selectedAction;

      final searchableText = [
        log.actor,
        log.role,
        log.branchId ?? '',
        log.action,
        log.entity,
        log.entityId,
        log.oldValue,
        log.newValue,
      ].join(' ').toLowerCase();

      final matchesSearch =
          query.isEmpty || searchableText.contains(query);

      return matchesToday && matchesAction && matchesSearch;
    }).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  String formatTimestamp(DateTime dateTime) {
    final day = dateTime.day.toString().padLeft(2, '0');
    final month = dateTime.month.toString().padLeft(2, '0');
    final year = dateTime.year;

    final hour =
        dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;

    final minute =
        dateTime.minute.toString().padLeft(2, '0');

    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/$year  $hour:$minute $period';
  }

  String formatShortTime(DateTime dateTime) {
    final hour =
        dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;

    final minute =
        dateTime.minute.toString().padLeft(2, '0');

    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<AuditLogEntry>>(
      valueListenable: AuditLogStore.logs,
      builder: (context, auditLogEntries, child) {
        final logs = filteredLogs;

        return Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Audit Logs',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),

                  const SizedBox(height: 6),

                  const Text(
                    'Monitor important activities performed across the system.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // SUMMARY CARDS
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(
                          title: 'Total Activities',
                          count: totalActivities,
                          icon: Icons.receipt_long_outlined,
                          isSelected:
                              selectedActivityView == 'total',
                          onTap: () {
                            setState(() {
                              selectedActivityView = 'total';
                            });
                          },
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: _summaryCard(
                          title: "Today's Activities",
                          count: todaysActivities,
                          icon: Icons.today_outlined,
                          isSelected:
                              selectedActivityView == 'today',
                          onTap: () {
                            setState(() {
                              selectedActivityView = 'today';
                            });
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 26),

                  // ACTIVITY RECORDS HEADING
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Activity Records',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),

                      Row(
                        children: [
                          const Icon(
                            Icons.lock_outline,
                            size: 15,
                            color: AppColors.success,
                          ),

                          const SizedBox(width: 5),

                          Text(
                            'Read only',
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // SEARCH
                  TextField(
                    controller: searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search activity, user or ID',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchController.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                searchController.clear();
                                setState(() {});
                              },
                            ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: Colors.grey.shade200,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // ACTION FILTER
                  DropdownButtonFormField<String>(
                    initialValue: actionFilters.contains(selectedAction)
                        ? selectedAction
                        : 'All Actions',
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Filter by action',
                      prefixIcon: const Icon(Icons.filter_list),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: actionFilters.map((action) {
                      return DropdownMenuItem<String>(
                        value: action,
                        child: Text(action),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        selectedAction = value;
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  // RECORD COUNT
                  Text(
                    '${logs.length} record${logs.length == 1 ? '' : 's'} found',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // ACTIVITY LIST
                  if (logs.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(30),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 38,
                            color: AppColors.textSecondary,
                          ),

                          SizedBox(height: 12),

                          Text(
                            'No activity records found',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          SizedBox(height: 5),

                          Text(
                            'Try changing your search or filter.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.grey.shade200,
                        ),
                      ),
                      child: Column(
                        children: [
                          for (int i = 0; i < logs.length; i++) ...[
                            _activityEntry(logs[i]),

                            if (i != logs.length - 1)
                              Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: Colors.grey.shade200,
                              ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // ======================================================
  // SUMMARY CARD
  // ======================================================

  Widget _summaryCard({
    required String title,
    required int count,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected ? AppColors.primary : Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : Colors.grey.shade200,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon,
                size: 23,
                color: isSelected
                    ? Colors.white
                    : AppColors.accent,
              ),

              const SizedBox(height: 13),

              Text(
                '$count',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: isSelected
                      ? Colors.white
                      : AppColors.primary,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? Colors.white70
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ======================================================
  // INDIVIDUAL ACTIVITY ENTRY
  // ======================================================

  Widget _activityEntry(AuditLogEntry log) {
    return Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.transparent,
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 5,
        ),
        childrenPadding: const EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16,
        ),
        leading: CircleAvatar(
          radius: 19,
          backgroundColor:
              AppColors.primary.withValues(alpha: 0.08),
          child: Icon(
            _getActionIcon(log.action),
            size: 19,
            color: AppColors.primary,
          ),
        ),
        title: Text(
          log.action,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${log.actor}  •  ${log.role}  •  ${formatShortTime(log.timestamp)}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        children: [
          const Divider(),

          _detailRow('Actor', log.actor),
          _detailRow('Role', log.role),
          if (log.branchId != null && log.branchId!.isNotEmpty)
            _detailRow('Branch ID', log.branchId!),
          _detailRow('Action', log.action),
          _detailRow('Entity', log.entity),
          _detailRow('Entity ID', log.entityId),
          _detailRow(
            'Timestamp',
            formatTimestamp(log.timestamp),
          ),

          const SizedBox(height: 14),

          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Value Changes',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.primary,
              ),
            ),
          ),

          const SizedBox(height: 10),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _valueBox(
                  title: 'OLD VALUE',
                  value: log.oldValue,
                  color: AppColors.error,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: _valueBox(
                  title: 'NEW VALUE',
                  value: log.newValue,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ======================================================
  // ACTION ICON
  // ======================================================

  IconData _getActionIcon(String action) {
    final value = action.toLowerCase();

    if (value.contains('price')) {
      return Icons.currency_rupee;
    }

    if (value.contains('employee') ||
        value.contains('account')) {
      return Icons.person_outline;
    }

    if (value.contains('branch')) {
      return Icons.store_outlined;
    }

    if (value.contains('expense')) {
      return Icons.payments_outlined;
    }

    if (value.contains('archived') ||
        value.contains('restored')) {
      return Icons.archive_outlined;
    }

    if (value.contains('attendance')) {
      return Icons.access_time;
    }

    if (value.contains('bill') ||
        value.contains('refund')) {
      return Icons.receipt_long_outlined;
    }

    return Icons.history;
  }

  // ======================================================
  // DETAIL ROW
  // ======================================================

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // OLD / NEW VALUE BOX
  // ======================================================

  Widget _valueBox({
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: color.withValues(alpha: 0.20),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 10,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            value,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
