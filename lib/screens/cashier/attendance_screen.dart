
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/employee_model.dart';
import '../../services/branch_store.dart';

class AttendanceScreen extends StatefulWidget {
  final String? assignedBranchId;

  const AttendanceScreen({
    super.key,
    required this.assignedBranchId,
  });

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  String selectedFilter = 'All';

  String? get cashierBranchName {
    if (widget.assignedBranchId == null ||
        widget.assignedBranchId!.isEmpty) {
      return null;
    }

    try {
      return BranchStore.branches.value
          .firstWhere(
            (branch) => branch.id == widget.assignedBranchId,
          )
          .name;
    } catch (_) {
      return null;
    }
  }

  DateTime get today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();

    _initializeAttendance();

    EmployeeStore.employees.addListener(_onDataChanged);
    BranchStore.branches.addListener(_onDataChanged);
    EmployeeStore.attendanceRevision.addListener(_onDataChanged);
  }

  @override
  void dispose() {
    EmployeeStore.employees.removeListener(_onDataChanged);
    BranchStore.branches.removeListener(_onDataChanged);
    EmployeeStore.attendanceRevision.removeListener(_onDataChanged);
    super.dispose();
  }

  
  void _onDataChanged() {
    if (!mounted) return;

    // Only rebuild the UI here.
    // Do not initialise attendance from inside this listener.
    setState(() {});
  }


  void _initializeAttendance() {
    final branchName = cashierBranchName;
    if (branchName == null) return;

    final branchEmployees = EmployeeStore.employees.value.where(
      (employee) =>
          employee.branch == branchName && employee.isActive,
    );

    EmployeeStore.initializeSampleAttendance(
      branchEmployees: branchEmployees,
      date: today,
    );
  }

  List<Employee> get employees {
    final branchName = cashierBranchName;

    if (branchName == null) return [];

    return EmployeeStore.employees.value.where((employee) {
      return employee.branch == branchName && employee.isActive;
    }).toList();
  }

  String get currentDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];

    return '${today.day} ${months[today.month - 1]} ${today.year}';
  }

  String formatTime(DateTime dateTime) {
    return TimeOfDay.fromDateTime(dateTime).format(context);
  }

  DateTime minutePrecision(DateTime dateTime) {
    return DateTime(
      dateTime.year,
      dateTime.month,
      dateTime.day,
      dateTime.hour,
      dateTime.minute,
    );
  }

  AttendanceRecord getRecord(Employee employee) {
    return EmployeeStore.getAttendanceRecord(employee, today);
  }

  String getEmployeeStatus(Employee employee) {
    final record = getRecord(employee);

    if (record.status == 'Absent' ||
        record.status == 'Not Marked') {
      return 'OUT';
    }

    if (record.missingOut) return 'MISSING OUT';

    if (record.inTime != null && record.outTime == null) {
      return 'IN';
    }

    return 'OUT';
  }

  int get inCount =>
      employees.where((e) => getEmployeeStatus(e) == 'IN').length;

  int get outCount =>
      employees.where((e) => getEmployeeStatus(e) == 'OUT').length;

  int get missingOutCount =>
      employees.where((e) => getEmployeeStatus(e) == 'MISSING OUT').length;

  Future<DateTime?> showRestrictedOutTimePicker({
    required DateTime minimum,
    required DateTime maximum,
  }) async {
    int selectedHour = maximum.hour;
    int selectedMinute = maximum.minute;

    final hourOptions = List<int>.generate(
      maximum.hour - minimum.hour + 1,
      (index) => minimum.hour + index,
    );

    int minimumMinuteForHour(int hour) {
      return hour == minimum.hour ? minimum.minute : 0;
    }

    int maximumMinuteForHour(int hour) {
      return hour == maximum.hour ? maximum.minute : 59;
    }

    return showDialog<DateTime>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final minMinute = minimumMinuteForHour(selectedHour);
            final maxMinute = maximumMinuteForHour(selectedHour);

            final minuteOptions = List<int>.generate(
              maxMinute - minMinute + 1,
              (index) => minMinute + index,
            );

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: const Text('Select OUT Time'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Choose the employee departure time.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Allowed: ${formatTime(minimum)} to ${formatTime(maximum)}',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Hour',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<int>(
                              value: selectedHour,
                              isExpanded: true,
                              decoration: InputDecoration(
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              items: hourOptions.map((hour) {
                                return DropdownMenuItem<int>(
                                  value: hour,
                                  child: Text(
                                    TimeOfDay(
                                      hour: hour,
                                      minute: 0,
                                    ).format(context),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value == null) return;

                                setDialogState(() {
                                  selectedHour = value;
                                  selectedMinute = selectedMinute
                                      .clamp(
                                        minimumMinuteForHour(value),
                                        maximumMinuteForHour(value),
                                      )
                                      .toInt();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Minute',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<int>(
                              value: selectedMinute,
                              isExpanded: true,
                              decoration: InputDecoration(
                                contentPadding:
                                    const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              items: minuteOptions.map((minute) {
                                return DropdownMenuItem<int>(
                                  value: minute,
                                  child: Text(
                                    minute.toString().padLeft(2, '0'),
                                  ),
                                );
                              }).toList(),
                              onChanged: (value) {
                                if (value == null) return;
                                setDialogState(() {
                                  selectedMinute = value;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'You cannot select a time later than when you opened this picker.',
                    style: TextStyle(
                      color: AppColors.warning,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final selected = DateTime(
                      maximum.year,
                      maximum.month,
                      maximum.day,
                      selectedHour,
                      selectedMinute,
                    );

                    if (selected.isBefore(minimum) ||
                        selected.isAfter(maximum)) {
                      return;
                    }

                    Navigator.pop(dialogContext, selected);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Use Time'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  
  Future<void> markAttendance(Employee employee) async {
    if (employee.branch != cashierBranchName || !employee.isActive) {
      showMessage(
        'This employee does not belong to your assigned branch.',
        isError: true,
      );
      return;
    }

    final record = getRecord(employee);
    final currentStatus = getEmployeeStatus(employee);

    final action = currentStatus == 'IN' ? 'OUT' : 'IN';

    final currentMinute = minutePrecision(DateTime.now());

    if (action == 'IN') {
      EmployeeStore.markPresent(
        employee.id,
        today,
        currentMinute,
      );
    } else {
      if (record.inTime == null || record.outTime != null) {
        showMessage(
          'No active IN session found for this employee.',
          isError: true,
        );
        return;
      }

      if (currentMinute.isBefore(record.inTime!)) {
        showMessage(
          'OUT time cannot be earlier than IN time.',
          isError: true,
        );
        return;
      }

      // Record OUT immediately using the current time.
      EmployeeStore.updateOutTime(
        employee.id,
        today,
        currentMinute,
      );
    }

    if (!mounted) return;

    setState(() {
      selectedFilter = getEmployeeStatus(employee);
    });

    showMessage(
      '${employee.name} marked $action successfully at ${formatTime(currentMinute)}.',
    );
  }


  void showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? AppColors.error : AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              _buildSummaryCards(),
              const SizedBox(height: 25),
              _buildRosterHeader(),
              const SizedBox(height: 12),
              _buildEmployeeRoster(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final branchName = cashierBranchName ?? 'Branch not assigned';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Attendance',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '$branchName • $currentDate',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Manage your branch employee attendance.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.highlight,
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.fact_check_outlined,
            color: AppColors.primary,
            size: 25,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCards() {
    return Row(
      children: [
        Expanded(
          child: _summaryCard(
            'IN',
            inCount.toString(),
            Icons.login_rounded,
            AppColors.success,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _summaryCard(
            'OUT',
            outCount.toString(),
            Icons.logout_rounded,
            AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _summaryCard(
            'MISSING OUT',
            missingOutCount.toString(),
            Icons.warning_amber_rounded,
            AppColors.warning,
          ),
        ),
      ],
    );
  }

  Widget _summaryCard(
    String title,
    String count,
    IconData icon,
    Color color,
  ) {
    final isSelected = selectedFilter == title;

    return InkWell(
      onTap: () {
        setState(() {
          selectedFilter = isSelected ? 'All' : title;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.highlight
              : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.accent
                : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 19),
            const SizedBox(height: 6),
            Text(
              count,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRosterHeader() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'Employee Roster',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          '${employees.length} employees',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildEmployeeRoster() {
    final filteredEmployees = employees.where((employee) {
      if (selectedFilter == 'All') return true;
      return getEmployeeStatus(employee) == selectedFilter;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedFilter != 'All')
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Text(
                  'Showing: $selectedFilter',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    setState(() {
                      selectedFilter = 'All';
                    });
                  },
                  child: const Text('Show All'),
                ),
              ],
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.border),
          ),
          child: filteredEmployees.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(25),
                  child: Center(
                    child: Text(
                      cashierBranchName == null
                          ? 'No branch is assigned to this cashier.'
                          : 'No active employees found for $cashierBranchName.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: filteredEmployees.map(_employeeTile).toList(),
                ),
        ),
      ],
    );
  }

  Widget _employeeTile(Employee employee) {
    final status = getEmployeeStatus(employee);
    final isIn = status == 'IN';
    final isMissing = status == 'MISSING OUT';

    final record = getRecord(employee);
    final inAt = record.inTime;
    final outAt = record.outTime;

    final Color statusColor = isMissing
        ? AppColors.warning
        : isIn
            ? AppColors.success
            : AppColors.textSecondary;

    final Color statusBackground = isMissing
        ? const Color(0xFFFFF3DD)
        : isIn
            ? const Color(0xFFE5F2E9)
            : AppColors.highlight;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.highlight,
                child: Text(
                  employee.name
                      .split(' ')
                      .where((part) => part.isNotEmpty)
                      .map((part) => part[0])
                      .take(2)
                      .join()
                      .toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${employee.id} • ${employee.role}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusBackground,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _timeInfo(
                  Icons.login_rounded,
                  'IN: ${inAt == null ? '--' : formatTime(inAt)}',
                ),
              ),
              Expanded(
                child: _timeInfo(
                  Icons.logout_rounded,
                  'OUT: ${outAt == null ? '--' : formatTime(outAt)}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => markAttendance(employee),
              icon: Icon(
                isIn || isMissing
                    ? Icons.logout_rounded
                    : Icons.login_rounded,
                size: 17,
              ),
              label: Text(
                isIn || isMissing ? 'Tap OUT' : 'Tap IN',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
            ),
          ),
          if (isMissing) ...[
            const SizedBox(height: 7),
            const Text(
              'Select the actual OUT time when recording departure.',
              style: TextStyle(
                color: AppColors.warning,
                fontSize: 10,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _timeInfo(IconData icon, String value) {
    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
