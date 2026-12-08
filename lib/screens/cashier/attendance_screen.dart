
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/employee_model.dart';

DateTime _sampleTime(int hour, int minute) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, hour, minute);
}

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  // Cashier attendance is restricted to Main Branch.
  static const String cashierBranchName = 'Main Branch';

  String selectedFilter = 'All';

  // Attendance sessions are UI-only demo data.
  // Employee details come from EmployeeStore.
  final Map<String, List<Map<String, dynamic>>> attendanceSessions = {};

  @override
  void initState() {
    super.initState();

    _initializeAttendanceSessions();

    EmployeeStore.employees.addListener(_onEmployeesChanged);
  }

  @override
  void dispose() {
    EmployeeStore.employees.removeListener(_onEmployeesChanged);
    super.dispose();
  }

  void _onEmployeesChanged() {
    if (!mounted) return;

    setState(() {
      _initializeNewEmployeeSessions();
    });
  }

  // Create initial sample sessions for existing employees.
  void _initializeAttendanceSessions() {
    final branchEmployees = EmployeeStore.employees.value.where(
      (employee) =>
          employee.branch == cashierBranchName && employee.isActive,
    );

    int sampleIndex = 0;

    for (final employee in branchEmployees) {
      if (attendanceSessions.containsKey(employee.id)) {
        continue;
      }

      if (employee.attendanceStatus == 'Present') {
        attendanceSessions[employee.id] = [
          {
            'inAt': _sampleTime(9, 0 + sampleIndex * 5),
            'outAt': null,
            'missingOut': false,
          },
        ];
      } else {
        attendanceSessions[employee.id] = [];
      }

      sampleIndex++;
    }
  }

  // New employees added by Admin automatically get an empty session list.
  void _initializeNewEmployeeSessions() {
    final branchEmployees = EmployeeStore.employees.value.where(
      (employee) =>
          employee.branch == cashierBranchName && employee.isActive,
    );

    for (final employee in branchEmployees) {
      attendanceSessions.putIfAbsent(employee.id, () => []);
    }
  }

  List<Employee> get employees {
    return EmployeeStore.employees.value.where((employee) {
      return employee.branch == cashierBranchName && employee.isActive;
    }).toList();
  }

  String get currentDate {
    final now = DateTime.now();

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    return '${now.day} ${months[now.month - 1]} ${now.year}';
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

  List<Map<String, dynamic>> getSessions(Employee employee) {
    return attendanceSessions.putIfAbsent(employee.id, () => []);
  }

  Map<String, dynamic>? getLatestSession(Employee employee) {
    final sessions = getSessions(employee);

    if (sessions.isEmpty) return null;

    return sessions.last;
  }

  String getEmployeeStatus(Employee employee) {
    final latest = getLatestSession(employee);

    if (latest == null) return 'OUT';
    if (latest['outAt'] != null) return 'OUT';
    if (latest['missingOut'] == true) return 'MISSING OUT';

    return 'IN';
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

                                  final lower =
                                      minimumMinuteForHour(value);
                                  final upper =
                                      maximumMinuteForHour(value);

                                  selectedMinute = selectedMinute
                                      .clamp(lower, upper)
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
    final currentStatus = getEmployeeStatus(employee);

    final action = currentStatus == 'IN' ||
            currentStatus == 'MISSING OUT'
        ? 'OUT'
        : 'IN';

    final openedAt = DateTime.now();
    final currentMinute = minutePrecision(openedAt);

    DateTime selectedDateTime = currentMinute;

    if (action == 'OUT') {
      final latestSession = getLatestSession(employee);

      if (latestSession == null || latestSession['outAt'] != null) {
        showMessage(
          'No active IN session found for this employee.',
          isError: true,
        );
        return;
      }

      final inAt = latestSession['inAt'] as DateTime;
      final minimum = minutePrecision(inAt);
      final maximum = currentMinute;

      if (minimum.isAfter(maximum)) {
        showMessage(
          'The OUT time cannot be earlier than the employee IN time.',
          isError: true,
        );
        return;
      }

      final pickedDateTime = await showRestrictedOutTimePicker(
        minimum: minimum,
        maximum: maximum,
      );

      if (!mounted || pickedDateTime == null) return;

      selectedDateTime = pickedDateTime;

      if (selectedDateTime.isAfter(maximum) ||
          selectedDateTime.isBefore(minimum)) {
        showMessage(
          'Please select a valid OUT time.',
          isError: true,
        );
        return;
      }
    }

    if (!mounted) return;

    final timestamp = formatTime(selectedDateTime);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text('Confirm $action'),
          content: Text(
            'Mark ${employee.name} as $action at $timestamp?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      final sessions = getSessions(employee);

      if (action == 'IN') {
        sessions.add({
          'inAt': currentMinute,
          'outAt': null,
          'missingOut': false,
        });
      } else {
        if (sessions.isNotEmpty) {
          final latestSession = sessions.last;

          latestSession['outAt'] = selectedDateTime;
          latestSession['missingOut'] = false;
        }
      }

      selectedFilter = getEmployeeStatus(employee);
    });

    // Present means the employee attended today.
    // It remains Present even after the employee records OUT.
    EmployeeStore.updateAttendance(employee.id, 'Present');

    showMessage(
      '${employee.name} marked $action successfully at $timestamp.',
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
                'Main Branch • $currentDate',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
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
              ? const Padding(
                  padding: EdgeInsets.all(25),
                  child: Center(
                    child: Text(
                      'No employees found.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                )
              : Column(
                  children: filteredEmployees.map((employee) {
                    return _employeeTile(employee);
                  }).toList(),
                ),
        ),
      ],
    );
  }

  Widget _employeeTile(Employee employee) {
    final status = getEmployeeStatus(employee);
    final isIn = status == 'IN';
    final isMissing = status == 'MISSING OUT';

    final latestSession = getLatestSession(employee);
    final DateTime? inAt = latestSession?['inAt'] as DateTime?;
    final DateTime? outAt = latestSession?['outAt'] as DateTime?;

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
