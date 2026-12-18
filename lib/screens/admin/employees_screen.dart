
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/employee_model.dart';
import '../../services/branch_store.dart';

// ======================================================
// ATTENDANCE MODEL
// ======================================================

class AttendanceRecord {
  final String date;
  final String checkIn;
  final String checkOut;
  final double hoursWorked;
  final String status;

  const AttendanceRecord({
    required this.date,
    required this.checkIn,
    required this.checkOut,
    required this.hoursWorked,
    required this.status,
  });
}

// ======================================================
// EMPLOYEES SCREEN
// ======================================================

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final TextEditingController searchController =
      TextEditingController();

  String selectedBranch = 'All Branches';
  String selectedFilter = 'All';

  // Dynamically get branches from the shared BranchStore.
  List<String> get branches {
    return [
      'All Branches',
      ...BranchStore.branches.value.map((branch) => branch.name),
    ];
  }

  final List<String> roles = [
    'Cashier',
    'Manager',
    'Chef',
    'Kitchen Staff',
    'Waiter',
    'Delivery Staff',
    'Other',
  ];

  // ====================================================
  // DEMO ATTENDANCE HISTORY
  // ====================================================

  final Map<String, List<AttendanceRecord>> attendanceData = {
    'EMP001': [
      AttendanceRecord(
        date: '07 Dec 2026',
        checkIn: '09:00 AM',
        checkOut: '05:30 PM',
        hoursWorked: 8.5,
        status: 'Present',
      ),
      AttendanceRecord(
        date: '06 Dec 2026',
        checkIn: '09:10 AM',
        checkOut: '05:30 PM',
        hoursWorked: 8.3,
        status: 'Present',
      ),
      AttendanceRecord(
        date: '05 Dec 2026',
        checkIn: '09:00 AM',
        checkOut: '05:00 PM',
        hoursWorked: 8.0,
        status: 'Present',
      ),
    ],
    'EMP002': [
      AttendanceRecord(
        date: '07 Dec 2026',
        checkIn: '09:00 AM',
        checkOut: '06:00 PM',
        hoursWorked: 9.0,
        status: 'Present',
      ),
      AttendanceRecord(
        date: '06 Dec 2026',
        checkIn: '09:15 AM',
        checkOut: '05:30 PM',
        hoursWorked: 8.25,
        status: 'Present',
      ),
    ],
    'EMP003': [
      AttendanceRecord(
        date: '07 Dec 2026',
        checkIn: '10:00 AM',
        checkOut: '06:00 PM',
        hoursWorked: 8.0,
        status: 'Present',
      ),
    ],
    'EMP004': [
      AttendanceRecord(
        date: '07 Dec 2026',
        checkIn: '09:00 AM',
        checkOut: '05:00 PM',
        hoursWorked: 8.0,
        status: 'Present',
      ),
    ],
  };

  // ====================================================
  // LIFECYCLE
  // ====================================================

  @override
  void initState() {
    super.initState();

    EmployeeStore.employees.addListener(_onEmployeesChanged);
    BranchStore.branches.addListener(_onBranchesChanged);
  }

  void _onEmployeesChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  void _onBranchesChanged() {
    if (!mounted) return;

    setState(() {
      // If the selected branch is no longer available,
      // return the filter to All Branches.
      if (!branches.contains(selectedBranch)) {
        selectedBranch = 'All Branches';
      }
    });
  }

  @override
  void dispose() {
    EmployeeStore.employees.removeListener(_onEmployeesChanged);
    BranchStore.branches.removeListener(_onBranchesChanged);
    searchController.dispose();
    super.dispose();
  }

  // ====================================================
  // SHARED EMPLOYEE DATA
  // ====================================================

  List<Employee> get allEmployees => EmployeeStore.employees.value;

  List<Employee> get filteredEmployees {
    final query = searchController.text.toLowerCase();

    return allEmployees.where((employee) {
      final matchesBranch = selectedBranch == 'All Branches' ||
          employee.branch == selectedBranch;

      final matchesSearch =
          employee.name.toLowerCase().contains(query) ||
          employee.id.toLowerCase().contains(query) ||
          employee.branch.toLowerCase().contains(query) ||
          employee.phone.toLowerCase().contains(query) ||
          employee.role.toLowerCase().contains(query);

      final matchesStatus = selectedFilter == 'All' ||
          (selectedFilter == 'Active' && employee.isActive) ||
          (selectedFilter == 'Inactive' && !employee.isActive);

      return matchesBranch && matchesSearch && matchesStatus;
    }).toList();
  }

  int get activeCount =>
      allEmployees.where((employee) => employee.isActive).length;

  int get inactiveCount =>
      allEmployees.where((employee) => !employee.isActive).length;

  // ====================================================
  // ADD EMPLOYEE
  // ====================================================

  Future<void> showAddEmployeeDialog() async {
    final availableBranches = branches
        .where((branch) => branch != 'All Branches')
        .toList();

    if (availableBranches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a branch before adding employees.'),
        ),
      );
      return;
    }

    final initialBranch = selectedBranch != 'All Branches' &&
            availableBranches.contains(selectedBranch)
        ? selectedBranch
        : availableBranches.first;

    final added = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AddEmployeeDialog(
          roles: roles,
          branches: availableBranches,
          initialBranch: initialBranch,
        );
      },
    );

    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Employee added successfully.'),
        ),
      );
    }
  }

  // ====================================================
  // RENAME EMPLOYEE
  // ====================================================

  Future<void> renameEmployee(Employee employee) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return RenameEmployeeDialog(employee: employee);
      },
    );

    if (updated == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Employee name updated successfully.'),
        ),
      );
    }
  }

  // ====================================================
  // DEACTIVATE / ACTIVATE EMPLOYEE
  // ====================================================

  void toggleEmployeeStatus(Employee employee) {
    final action = employee.isActive ? 'Deactivate' : 'Activate';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('$action Employee'),
          content: Text(
            'Are you sure you want to $action ${employee.name}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: employee.isActive
                    ? AppColors.error
                    : AppColors.success,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                EmployeeStore.updateEmployeeStatus(
                  employee.id,
                  !employee.isActive,
                );
                Navigator.pop(dialogContext);
              },
              child: Text(action),
            ),
          ],
        );
      },
    );
  }

  // ====================================================
  // ATTENDANCE HISTORY
  // ====================================================

  void showAttendanceHistory(Employee employee) {
    final records = attendanceData[employee.id] ?? [];

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text('${employee.name} - Attendance'),
          content: SizedBox(
            width: 520,
            child: records.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No attendance history available yet.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : SingleChildScrollView(
                    child: Column(
                      children: records.map((record) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    record.date,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  _statusBadge(record.status),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text('Check In: ${record.checkIn}'),
                              Text('Check Out: ${record.checkOut}'),
                              Text(
                                'Hours Worked: ${record.hoursWorked.toStringAsFixed(1)} hrs',
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  // ====================================================
  // HOURS WORKED SUMMARY
  // ====================================================

  void showHoursSummary(Employee employee) {
    final records = attendanceData[employee.id] ?? [];

    final totalHours = records.fold<double>(
      0,
      (sum, record) => sum + record.hoursWorked,
    );

    final totalDays = records
        .where((record) => record.status == 'Present')
        .length;

    final averageHours = totalDays == 0 ? 0.0 : totalHours / totalDays;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Hours Worked Summary'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  employee.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                _summaryRow('Employee ID', employee.id),
                _summaryRow('Branch', employee.branch),
                _summaryRow('Days Present', '$totalDays days'),
                _summaryRow(
                  'Total Hours',
                  '${totalHours.toStringAsFixed(1)} hrs',
                ),
                _summaryRow(
                  'Average Hours / Day',
                  '${averageHours.toStringAsFixed(1)} hrs',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  // ====================================================
  // REUSABLE UI HELPERS
  // ====================================================

  Widget _dialogLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 19),
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.primary),
      ),
    );
  }

  Widget _statusBadge(String status) {
    final bool positive = status == 'Present' || status == 'Active';

    final Color badgeColor = positive
        ? AppColors.success
        : status == 'Not Marked'
            ? AppColors.warning
            : AppColors.error;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: badgeColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  // ====================================================
  // SUMMARY CARD
  // ====================================================

  Widget _buildSummaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 21),
                const Spacer(),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              title,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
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

  Widget _buildEmployeeCard(Employee employee) {
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 23,
                backgroundColor:
                    AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  employee.name.isNotEmpty
                      ? employee.name[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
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
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      employee.id,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              _statusBadge(employee.isActive ? 'Active' : 'Inactive'),
              PopupMenuButton<String>(
                tooltip: 'Employee actions',
                onSelected: (value) {
                  if (value == 'rename') {
                    renameEmployee(employee);
                  } else if (value == 'status') {
                    toggleEmployeeStatus(employee);
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'rename',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 19),
                        SizedBox(width: 10),
                        Text('Rename'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'status',
                    child: Row(
                      children: [
                        Icon(
                          employee.isActive
                              ? Icons.person_off_outlined
                              : Icons.person_outline,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          employee.isActive
                              ? 'Deactivate'
                              : 'Activate',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 15),
          Divider(color: AppColors.border),
          const SizedBox(height: 10),
          _employeeInfo(
            Icons.store_outlined,
            'Branch',
            employee.branch,
          ),
          _employeeInfo(
            Icons.work_outline,
            'Role',
            employee.role,
          ),
          _employeeInfo(
            Icons.phone_outlined,
            'Phone',
            employee.phone,
          ),
          _employeeInfo(
            Icons.access_time,
            'Attendance',
            employee.attendanceStatus,
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: [
              OutlinedButton.icon(
                onPressed: () => showAttendanceHistory(employee),
                icon: const Icon(Icons.history, size: 17),
                label: const Text('Attendance History'),
              ),
              OutlinedButton.icon(
                onPressed: () => showHoursSummary(employee),
                icon: const Icon(Icons.schedule, size: 17),
                label: const Text('Hours Summary'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _employeeInfo(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            icon,
            size: 17,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: 85,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ====================================================
  // MAIN SCREEN UI
  // ====================================================

  @override
  Widget build(BuildContext context) {
    final visibleEmployees = filteredEmployees;

    return Container(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Employee Management',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'Manage employees across your branches',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: showAddEmployeeDialog,
                  icon: const Icon(Icons.add, size: 19),
                  label: const Text('Add Employee'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // SUMMARY CARDS
            Row(
              children: [
                _buildSummaryCard(
                  'Total Employees',
                  '${allEmployees.length}',
                  Icons.people_outline,
                  AppColors.primary,
                ),
                const SizedBox(width: 12),
                _buildSummaryCard(
                  'Active',
                  '$activeCount',
                  Icons.check_circle_outline,
                  AppColors.success,
                ),
                const SizedBox(width: 12),
                _buildSummaryCard(
                  'Inactive',
                  '$inactiveCount',
                  Icons.person_off_outlined,
                  AppColors.error,
                ),
              ],
            ),

            const SizedBox(height: 25),

            // BRANCH FILTER
            const Text(
              'Select Branch',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 9),

            SizedBox(
              width: 280,
              child: DropdownButtonFormField<String>(
                value: selectedBranch,
                isExpanded: true,
                decoration: _inputDecoration(
                  'Select branch',
                  Icons.store_outlined,
                ),
                items: branches.map((branch) {
                  return DropdownMenuItem(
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

            const SizedBox(height: 22),

            // SEARCH
            TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: _inputDecoration(
                'Search by name, ID, phone or role...',
                Icons.search,
              ),
            ),

            const SizedBox(height: 16),

            // ACTIVE / INACTIVE FILTERS
            Wrap(
              spacing: 9,
              children: ['All', 'Active', 'Inactive'].map((filter) {
                final isSelected = selectedFilter == filter;

                return ChoiceChip(
                  label: Text(filter),
                  selected: isSelected,
                  onSelected: (_) {
                    setState(() {
                      selectedFilter = filter;
                    });
                  },
                  selectedColor:
                      AppColors.primary.withValues(alpha: 0.15),
                  labelStyle: TextStyle(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.border,
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // EMPLOYEE LIST HEADER
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Employee List',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '${visibleEmployees.length} employees',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // EMPLOYEE LIST
            if (visibleEmployees.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(30),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.people_outline,
                      size: 38,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'No employees found',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Try changing your branch or search filters.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...visibleEmployees.map(_buildEmployeeCard),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// ADD EMPLOYEE DIALOG
// ======================================================

class AddEmployeeDialog extends StatefulWidget {
  final List<String> roles;
  final List<String> branches;
  final String initialBranch;

  const AddEmployeeDialog({
    super.key,
    required this.roles,
    required this.branches,
    required this.initialBranch,
  });

  @override
  State<AddEmployeeDialog> createState() =>
      _AddEmployeeDialogState();
}

class _AddEmployeeDialogState extends State<AddEmployeeDialog> {
  late final TextEditingController nameController;
  late final TextEditingController phoneController;

  String selectedRole = 'Cashier';
  late String employeeBranch;

  DateTime selectedJoiningDate =
      DateUtils.dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController();
    phoneController = TextEditingController();
    employeeBranch = widget.initialBranch;
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  InputDecoration inputDecoration(String hint, IconData icon) {
    return _employeeDialogInputDecoration(hint, icon);
  }

  Future<void> selectJoiningDate() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedJoiningDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: 'Select Employee Joining Date',
    );

    if (pickedDate != null) {
      setState(() {
        selectedJoiningDate = DateUtils.dateOnly(pickedDate);
      });
    }
  }

  void addEmployee() {
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter employee name and phone number.',
          ),
        ),
      );
      return;
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please enter a valid 10-digit phone number.',
          ),
        ),
      );
      return;
    }

    EmployeeStore.addEmployee(
      name: name,
      phone: phone,
      role: selectedRole,
      branch: employeeBranch,
      joiningDate: selectedJoiningDate,
    );

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: const Text(
        'Add Employee',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _employeeDialogLabel('Employee Name'),
              TextField(
                controller: nameController,
                decoration: inputDecoration(
                  'Enter employee name',
                  Icons.person_outline,
                ),
              ),

              const SizedBox(height: 16),

              _employeeDialogLabel('Phone Number'),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                decoration: inputDecoration(
                  'Enter 10-digit phone number',
                  Icons.phone_outlined,
                ),
              ),

              const SizedBox(height: 8),

              _employeeDialogLabel('Role'),
              DropdownButtonFormField<String>(
                value: selectedRole,
                decoration: inputDecoration(
                  'Select role',
                  Icons.work_outline,
                ),
                items: widget.roles.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Text(role),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      selectedRole = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 16),

              _employeeDialogLabel('Branch'),
              DropdownButtonFormField<String>(
                value: employeeBranch,
                decoration: inputDecoration(
                  'Select branch',
                  Icons.store_outlined,
                ),
                items: widget.branches.map((branch) {
                  return DropdownMenuItem(
                    value: branch,
                    child: Text(branch),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      employeeBranch = value;
                    });
                  }
                },
              ),

              const SizedBox(height: 16),

              _employeeDialogLabel('Joining Date'),

              InkWell(
                onTap: selectJoiningDate,
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 15,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_month_outlined,
                        color: AppColors.textSecondary,
                        size: 19,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${selectedJoiningDate.day.toString().padLeft(2, '0')}/'
                          '${selectedJoiningDate.month.toString().padLeft(2, '0')}/'
                          '${selectedJoiningDate.year}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      Icon(
                        Icons.arrow_drop_down,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'Cancel',
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: addEmployee,
          child: const Text('Add Employee'),
        ),
      ],
    );
  }
}

// ======================================================
// RENAME EMPLOYEE DIALOG
// ======================================================

class RenameEmployeeDialog extends StatefulWidget {
  final Employee employee;

  const RenameEmployeeDialog({
    super.key,
    required this.employee,
  });

  @override
  State<RenameEmployeeDialog> createState() =>
      _RenameEmployeeDialogState();
}

class _RenameEmployeeDialogState
    extends State<RenameEmployeeDialog> {
  late final TextEditingController nameController;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: widget.employee.name,
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  void saveChanges() {
    final newName = nameController.text.trim();

    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Employee name cannot be empty.'),
        ),
      );
      return;
    }

    EmployeeStore.updateEmployeeName(
      widget.employee.id,
      newName,
    );

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: const Text('Rename Employee'),
      content: TextField(
        controller: nameController,
        decoration: _employeeDialogInputDecoration(
          'Employee name',
          Icons.person_outline,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: saveChanges,
          child: const Text('Save Changes'),
        ),
      ],
    );
  }
}

// ======================================================
// SHARED DIALOG UI HELPERS
// ======================================================

Widget _employeeDialogLabel(String label) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      label,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
    ),
  );
}

InputDecoration _employeeDialogInputDecoration(
  String hint,
  IconData icon,
) {
  return InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, size: 19),
    filled: true,
    fillColor: AppColors.background,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: 12,
      vertical: 13,
    ),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: AppColors.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: AppColors.primary),
    ),
  );
}
