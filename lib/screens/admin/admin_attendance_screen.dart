
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../models/employee_model.dart';
import '../../services/branch_store.dart';

class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({super.key});

  @override
  State<AdminAttendanceScreen> createState() =>
      _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState
    extends State<AdminAttendanceScreen> {
  String selectedBranch = 'All Branches';
  DateTime selectedDate = DateUtils.dateOnly(DateTime.now());

  final TextEditingController searchController =
      TextEditingController();

  List<String> get branches => [
        'All Branches',
        ...BranchStore.branches.value.map((branch) => branch.name),
      ];

  @override
  void initState() {
    super.initState();

    EmployeeStore.initializeSampleAttendance(
      branchEmployees: EmployeeStore.employees.value.where(
        (employee) => employee.isActive,
      ),
      date: selectedDate,
    );

    EmployeeStore.employees.addListener(_onDataChanged);
    EmployeeStore.attendanceRevision.addListener(_onDataChanged);
    BranchStore.branches.addListener(_onDataChanged);
  }

  void _onDataChanged() {
    if (!mounted) return;

    setState(() {
      if (!branches.contains(selectedBranch)) {
        selectedBranch = 'All Branches';
      }
    });
  }

  @override
  void dispose() {
    EmployeeStore.employees.removeListener(_onDataChanged);
    EmployeeStore.attendanceRevision.removeListener(_onDataChanged);
    BranchStore.branches.removeListener(_onDataChanged);
    searchController.dispose();
    super.dispose();
  }

  // ====================================================
  // DATE AND TIME HELPERS
  // ====================================================

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String formatTime(DateTime? time) {
    if (time == null) return '--:--';

    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  String formatDuration(Duration duration) {
    return '${duration.inHours}h ${duration.inMinutes.remainder(60)}m';
  }

  DateTime _combineDateAndTime(DateTime date, TimeOfDay time) {
    return DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }

  // ====================================================
  // CUSTOM OUT TIME PICKER
  // ROLLING WHEELS + TAP TO TYPE
  // ====================================================

  Future<TimeOfDay?> _showOutTimePicker(
    TimeOfDay initialTime,
  ) async {
    int selectedHour = initialTime.hourOfPeriod == 0
        ? 12
        : initialTime.hourOfPeriod;

    int selectedMinute = initialTime.minute;
    bool isPM = initialTime.period == DayPeriod.pm;

    bool editingHour = false;
    bool editingMinute = false;

    final hourController = FixedExtentScrollController(
      initialItem: selectedHour - 1,
    );

    final minuteController = FixedExtentScrollController(
      initialItem: selectedMinute,
    );

    final periodController = FixedExtentScrollController(
      initialItem: isPM ? 1 : 0,
    );

    final hourTextController = TextEditingController(
      text: selectedHour.toString().padLeft(2, '0'),
    );

    final minuteTextController = TextEditingController(
      text: selectedMinute.toString().padLeft(2, '0'),
    );

    String? errorMessage;

    try {
      return await showDialog<TimeOfDay>(
        context: context,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              void finishHourEditing() {
                final value = int.tryParse(hourTextController.text);

                if (value == null || value < 1 || value > 12) {
                  setDialogState(() {
                    errorMessage = 'Enter an hour between 1 and 12.';
                    editingHour = false;
                  });
                  return;
                }

                selectedHour = value;
                hourController.jumpToItem(value - 1);

                setDialogState(() {
                  editingHour = false;
                  errorMessage = null;
                });
              }

              void finishMinuteEditing() {
                final value = int.tryParse(minuteTextController.text);

                if (value == null || value < 0 || value > 59) {
                  setDialogState(() {
                    errorMessage = 'Enter minutes between 00 and 59.';
                    editingMinute = false;
                  });
                  return;
                }

                selectedMinute = value;
                minuteController.jumpToItem(value);

                setDialogState(() {
                  editingMinute = false;
                  errorMessage = null;
                });
              }

              Widget buildEditableWheel({
                required bool isHour,
              }) {
                final isEditing = isHour ? editingHour : editingMinute;
                final textController =
                    isHour ? hourTextController : minuteTextController;

                if (isEditing) {
                  return Center(
                    child: SizedBox(
                      width: 65,
                      child: TextField(
                        controller: textController,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 2,
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF263A35),
                        ),
                        decoration: const InputDecoration(
                          counterText: '',
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            vertical: 8,
                          ),
                          enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: Color(0xFFD58B60),
                              width: 2,
                            ),
                          ),
                          focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(
                              color: Color(0xFF263A35),
                              width: 2,
                            ),
                          ),
                        ),
                        onSubmitted: (_) {
                          if (isHour) {
                            finishHourEditing();
                          } else {
                            finishMinuteEditing();
                          }
                        },
                        onTapOutside: (_) {
                          FocusScope.of(context).unfocus();

                          if (isHour) {
                            finishHourEditing();
                          } else {
                            finishMinuteEditing();
                          }
                        },
                      ),
                    ),
                  );
                }

                return Stack(
                  children: [
                    CupertinoPicker(
                      scrollController:
                          isHour ? hourController : minuteController,
                      itemExtent: 42,
                      onSelectedItemChanged: (index) {
                        setDialogState(() {
                          if (isHour) {
                            selectedHour = index + 1;
                            hourTextController.text =
                                selectedHour.toString().padLeft(2, '0');
                          } else {
                            selectedMinute = index;
                            minuteTextController.text =
                                selectedMinute.toString().padLeft(2, '0');
                          }
                          errorMessage = null;
                        });
                      },
                      children: List.generate(
                        isHour ? 12 : 60,
                        (index) => Center(
                          child: Text(
                            isHour
                                ? '${index + 1}'.padLeft(2, '0')
                                : index.toString().padLeft(2, '0'),
                            style: const TextStyle(
                              fontSize: 23,
                              color: Color(0xFF263A35),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Tap the selected wheel value to type directly.
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 51,
                      height: 42,
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () {
                          FocusScope.of(context).unfocus();

                          setDialogState(() {
                            if (isHour) {
                              editingHour = true;
                              editingMinute = false;
                              hourTextController.text =
                                  selectedHour.toString().padLeft(2, '0');
                            } else {
                              editingMinute = true;
                              editingHour = false;
                              minuteTextController.text =
                                  selectedMinute.toString().padLeft(2, '0');
                            }
                            errorMessage = null;
                          });
                        },
                      ),
                    ),
                  ],
                );
              }

              return Dialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Set OUT Time',
                        style: TextStyle(
                          color: Color(0xFF263A35),
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Roll the wheels or tap the hour/minute to type.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF858B87),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 20),

                      SizedBox(
                        height: 145,
                        child: Row(
                          children: [
                            Expanded(
                              child: buildEditableWheel(isHour: true),
                            ),
                            const Text(
                              ':',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF263A35),
                              ),
                            ),
                            Expanded(
                              child: buildEditableWheel(isHour: false),
                            ),
                            Expanded(
                              child: CupertinoPicker(
                                scrollController: periodController,
                                itemExtent: 42,
                                onSelectedItemChanged: (index) {
                                  setDialogState(() {
                                    isPM = index == 1;
                                    errorMessage = null;
                                  });
                                },
                                children: const [
                                  Center(
                                    child: Text(
                                      'AM',
                                      style: TextStyle(
                                        fontSize: 20,
                                        color: Color(0xFF263A35),
                                      ),
                                    ),
                                  ),
                                  Center(
                                    child: Text(
                                      'PM',
                                      style: TextStyle(
                                        fontSize: 20,
                                        color: Color(0xFF263A35),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (errorMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          errorMessage!,
                          style: const TextStyle(
                            color: Colors.red,
                            fontSize: 11,
                          ),
                        ),
                      ],

                      const SizedBox(height: 18),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pop(dialogContext);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF263A35),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                if (editingHour) {
                                  final value =
                                      int.tryParse(hourTextController.text);

                                  if (value == null ||
                                      value < 1 ||
                                      value > 12) {
                                    setDialogState(() {
                                      errorMessage =
                                          'Enter an hour between 1 and 12.';
                                    });
                                    return;
                                  }

                                  selectedHour = value;
                                }

                                if (editingMinute) {
                                  final value =
                                      int.tryParse(minuteTextController.text);

                                  if (value == null ||
                                      value < 0 ||
                                      value > 59) {
                                    setDialogState(() {
                                      errorMessage =
                                          'Enter minutes between 00 and 59.';
                                    });
                                    return;
                                  }

                                  selectedMinute = value;
                                }

                                final hour24 = selectedHour % 12 +
                                    (isPM ? 12 : 0);

                                Navigator.pop(
                                  dialogContext,
                                  TimeOfDay(
                                    hour: hour24,
                                    minute: selectedMinute,
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF263A35),
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Confirm'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      hourController.dispose();
      minuteController.dispose();
      periodController.dispose();
      hourTextController.dispose();
      minuteTextController.dispose();
    }
  }

  // ====================================================
  // DATE SELECTOR
  // ====================================================

  Future<void> selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );

    if (picked != null && mounted) {
      setState(() {
        selectedDate = DateUtils.dateOnly(picked);
      });
    }
  }

  // ====================================================
  // GET SHARED ATTENDANCE RECORD
  // ====================================================

  AttendanceRecord getRecord(Employee employee) {
    return EmployeeStore.getAttendanceRecord(
      employee,
      selectedDate,
    );
  }

  // ====================================================
  // DISPLAY STATUS
  // ====================================================

  String displayStatus(AttendanceRecord record) {
    if (record.status == 'Absent') return 'Absent';
    if (record.status == 'Not Marked') return 'Not Marked';

    if (record.inTime != null && record.outTime == null) {
      return 'IN';
    }

    if (record.inTime != null && record.outTime != null) {
      return 'Present';
    }

    return record.status;
  }

  // ====================================================
  // MARK PRESENT
  // ====================================================

  Future<void> markEmployeePresent(Employee employee) async {
    final now = DateTime.now();

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now),
      helpText: 'Select IN time',
    );

    if (pickedTime == null || !mounted) return;

    final inTime = _combineDateAndTime(
      selectedDate,
      pickedTime,
    );

    if (inTime.isAfter(DateTime.now()) &&
        DateUtils.isSameDay(selectedDate, DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('IN time cannot be in the future.'),
        ),
      );
      return;
    }

    EmployeeStore.markPresent(
      employee.id,
      selectedDate,
      inTime,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${employee.name} marked Present'),
        backgroundColor: const Color(0xFF263A35),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ====================================================
  // MARK ABSENT
  // ====================================================

  void markEmployeeAbsent(Employee employee) {
    EmployeeStore.markAbsent(
      employee.id,
      selectedDate,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${employee.name} marked Absent'),
        backgroundColor: const Color(0xFF263A35),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ====================================================
  // ADD OR CORRECT OUT TIME
  // ====================================================

  Future<void> editOutTime(
    Employee employee,
    AttendanceRecord record,
  ) async {
    if (record.inTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please set the IN time first.'),
        ),
      );
      return;
    }

    final pickedTime = await _showOutTimePicker(
      record.outTime != null
          ? TimeOfDay.fromDateTime(record.outTime!)
          : TimeOfDay.fromDateTime(DateTime.now()),
    );

    if (pickedTime == null || !mounted) return;

    final outTime = _combineDateAndTime(
      selectedDate,
      pickedTime,
    );

    if (!outTime.isAfter(record.inTime!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('OUT time must be after IN time.'),
        ),
      );
      return;
    }

    if (DateUtils.isSameDay(selectedDate, DateTime.now()) &&
        outTime.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error: Use current time or earlier.'),
        ),
      );
      return;
    }

    EmployeeStore.updateOutTime(
      employee.id,
      selectedDate,
      outTime,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${employee.name} OUT time updated'),
        backgroundColor: const Color(0xFF263A35),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ====================================================
  // MAIN SCREEN
  // ====================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAF7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFAFAF7),
        elevation: 0,
        title: const Text(
          'Attendance',
          style: TextStyle(
            color: Color(0xFF263A35),
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(
          color: Color(0xFF263A35),
        ),
      ),
      body: SafeArea(
        child: Builder(
          builder: (context) {
            final employees = EmployeeStore.employees.value;
            final query = searchController.text.toLowerCase().trim();

            final filteredEmployees = employees.where((employee) {
              final matchesBranch =
                  selectedBranch == 'All Branches' ||
                  employee.branch == selectedBranch;

              final joinedOnOrBefore = !DateUtils
                  .dateOnly(employee.joiningDate)
                  .isAfter(selectedDate);

              final matchesSearch =
                  employee.name.toLowerCase().contains(query) ||
                  employee.id.toLowerCase().contains(query);

              return matchesBranch &&
                  joinedOnOrBefore &&
                  matchesSearch;
            }).toList();

            final records = filteredEmployees.map((employee) {
              return EmployeeAttendanceEntry(
                employee: employee,
                record: getRecord(employee),
              );
            }).toList();

            final presentCount = records
                .where((entry) =>
                    entry.record.status == 'Present')
                .length;

            final absentCount = records
                .where((entry) =>
                    entry.record.status == 'Absent')
                .length;

            final notMarkedCount = records
                .where((entry) =>
                    entry.record.status != 'Present' &&
                    entry.record.status != 'Absent')
                .length;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Employee Attendance',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF263A35),
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Monitor and manage attendance across branches.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF858B87),
                    ),
                  ),
                  const SizedBox(height: 22),

                  // DATE SELECTOR

                  InkWell(
                    onTap: selectDate,
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: _cardDecoration(),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_outlined,
                            color: Color(0xFF263A35),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Selected Date',
                                  style: TextStyle(
                                    color: Color(0xFF858B87),
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatDate(selectedDate),
                                  style: const TextStyle(
                                    color: Color(0xFF263A35),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            color: Color(0xFF858B87),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // BRANCH FILTER

                  const Text(
                    'Select Branch',
                    style: TextStyle(
                      color: Color(0xFF263A35),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: _cardDecoration(),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedBranch,
                        isExpanded: true,
                        items: branches.map((branch) {
                          return DropdownMenuItem<String>(
                            value: branch,
                            child: Text(branch),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              selectedBranch = value;
                            });
                          }
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // ATTENDANCE SUMMARY

                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _summaryCard(
                        'Present',
                        '$presentCount',
                        Icons.check_circle_outline,
                        const Color(0xFF4D946A),
                        const Color(0xFFE5F0E9),
                      ),
                      _summaryCard(
                        'Absent',
                        '$absentCount',
                        Icons.cancel_outlined,
                        const Color(0xFFC56B55),
                        const Color(0xFFFFEAE5),
                      ),
                      _summaryCard(
                        'Not Marked',
                        '$notMarkedCount',
                        Icons.pending_outlined,
                        const Color(0xFFD58B60),
                        const Color(0xFFFFF3E8),
                      ),
                      _summaryCard(
                        'Total',
                        '${filteredEmployees.length}',
                        Icons.people_outline,
                        const Color(0xFF263A35),
                        const Color(0xFFE9EDE9),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // SEARCH

                  TextField(
                    controller: searchController,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Search employee...',
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Color(0xFF858B87),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFFEDEFEA),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: Color(0xFFEDEFEA),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // EMPLOYEE RECORDS HEADING

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Employee Records',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF263A35),
                        ),
                      ),
                      Text(
                        '${filteredEmployees.length} Employees',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF858B87),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  if (filteredEmployees.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(25),
                      decoration: _cardDecoration(),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 35,
                            color: Color(0xFF9AA39D),
                          ),
                          SizedBox(height: 10),
                          Text(
                            'No employees found',
                            style: TextStyle(
                              color: Color(0xFF263A35),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...records.map(
                      (entry) => _employeeCard(
                        entry.employee,
                        entry.record,
                      ),
                    ),

                  const SizedBox(height: 18),

                  // INFORMATION NOTE

                  Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF3E8),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFF0DFCF),
                      ),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Color(0xFFD58B60),
                          size: 19,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Attendance records are shared between Cashier and Admin '
                            'in temporary demo storage. They will reset when the app '
                            'restarts. Permanent storage is handled separately.',
                            style: TextStyle(
                              color: Color(0xFF80634F),
                              fontSize: 11,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  // ====================================================
  // SUMMARY CARD
  // ====================================================

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
    Color background,
  ) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 60) / 2,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: _cardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, color: color, size: 17),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF263A35),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              title,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF858B87),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ====================================================
  // EMPLOYEE CARD
  // ====================================================

  Widget _employeeCard(
    Employee employee,
    AttendanceRecord record,
  ) {
    final status = displayStatus(record);

    final Color statusColor;
    final Color statusBackground;

    if (status == 'IN') {
      statusColor = const Color(0xFF4D946A);
      statusBackground = const Color(0xFFE5F0E9);
    } else if (status == 'Present') {
      statusColor = const Color(0xFF4D946A);
      statusBackground = const Color(0xFFE5F0E9);
    } else if (status == 'Absent') {
      statusColor = const Color(0xFFC56B55);
      statusBackground = const Color(0xFFFFEAE5);
    } else {
      statusColor = const Color(0xFFD58B60);
      statusBackground = const Color(0xFFFFF3E8);
    }

    Duration? workedDuration;

    if (record.inTime != null && record.outTime != null) {
      workedDuration = record.outTime!.difference(record.inTime!);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFE9EDE9),
                child: Text(
                  employee.name.isNotEmpty
                      ? employee.name[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Color(0xFF263A35),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.name,
                      style: const TextStyle(
                        color: Color(0xFF263A35),
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${employee.role} • ${employee.branch}',
                      style: const TextStyle(
                        color: Color(0xFF858B87),
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'ID: ${employee.id}',
                      style: const TextStyle(
                        color: Color(0xFF858B87),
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
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),
          const Divider(
            height: 1,
            color: Color(0xFFEDEFEA),
          ),
          const SizedBox(height: 12),

          // IN AND OUT DETAILS

          Row(
            children: [
              Expanded(
                child: _timeDetail(
                  'IN TIME',
                  formatTime(record.inTime),
                  Icons.login,
                ),
              ),
              Expanded(
                child: _timeDetail(
                  'OUT TIME',
                  formatTime(record.outTime),
                  Icons.logout,
                ),
              ),
              Expanded(
                child: _timeDetail(
                  'HOURS',
                  workedDuration == null
                      ? '--'
                      : formatDuration(workedDuration),
                  Icons.access_time,
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          // ATTENDANCE ACTIONS

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: record.status == 'Present'
                      ? null
                      : () => markEmployeePresent(employee),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF4D946A),
                    side: const BorderSide(
                      color: Color(0xFF4D946A),
                    ),
                  ),
                  child: const Text(
                    'Mark Present',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: record.status == 'Absent'
                      ? null
                      : () => markEmployeeAbsent(employee),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFC56B55),
                    side: const BorderSide(
                      color: Color(0xFFC56B55),
                    ),
                  ),
                  child: const Text(
                    'Mark Absent',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),

          if (record.status == 'Present' &&
              record.inTime != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => editOutTime(employee, record),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: Text(
                  record.outTime == null
                      ? 'Add OUT Time'
                      : 'Correct OUT Time',
                  style: const TextStyle(fontSize: 11),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF263A35),
                  side: const BorderSide(
                    color: Color(0xFF263A35),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ====================================================
  // TIME DETAIL
  // ====================================================

  Widget _timeDetail(
    String label,
    String value,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(
          icon,
          size: 16,
          color: const Color(0xFF858B87),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: Color(0xFF858B87),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF263A35),
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // ====================================================
  // CARD DECORATION
  // ====================================================

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(
        color: const Color(0xFFEDEFEA),
      ),
    );
  }
}

// ======================================================
// EMPLOYEE + ATTENDANCE RECORD PAIR
// ======================================================

class EmployeeAttendanceEntry {
  final Employee employee;
  final AttendanceRecord record;

  EmployeeAttendanceEntry({
    required this.employee,
    required this.record,
  });
}
