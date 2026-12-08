
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/employee_model.dart';

class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({super.key});

  @override
  State<AdminAttendanceScreen> createState() =>
      _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState
    extends State<AdminAttendanceScreen> {
  String selectedBranch = 'All Branches';
  DateTime selectedDate = DateTime.now();

  final TextEditingController searchController =
      TextEditingController();

  final List<String> branches = [
    'All Branches',
    'Main Branch',
    'Andheri Branch',
    'Bandra Branch',
    'Powai Branch',
  ];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  void updateEmployeeAttendance(
    Employee employee,
    String status,
  ) {
    EmployeeStore.updateAttendance(employee.id, status);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${employee.name} marked $status',
        ),
        backgroundColor: const Color(0xFF263A35),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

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
        child: ValueListenableBuilder<List<Employee>>(
          valueListenable: EmployeeStore.employees,
          builder: (context, employees, child) {
            final filteredEmployees = employees.where((employee) {
              final matchesBranch =
                  selectedBranch == 'All Branches' ||
                  employee.branch == selectedBranch;
              
              final attendanceDate = DateUtils.dateOnly(selectedDate);

              final joinedOnOrBefore = !DateUtils
                  .dateOnly(employee.joiningDate)
                  .isAfter(attendanceDate);

              final query =
                  searchController.text.toLowerCase().trim();

              final matchesSearch =
                  employee.name.toLowerCase().contains(query) ||
                  employee.id.toString().toLowerCase().contains(query);

              return joinedOnOrBefore && matchesBranch && matchesSearch;
            }).toList();

            final presentCount = filteredEmployees
                .where((employee) =>
                    employee.attendanceStatus.toLowerCase() ==
                    'present')
                .length;

            final absentCount =
                filteredEmployees.length - presentCount;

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
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: const Color(0xFFEDEFEA),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_outlined,
                            color: Color(0xFF263A35),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFEDEFEA),
                      ),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedBranch,
                        isExpanded: true,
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
                  ),

                  const SizedBox(height: 18),

                  // ATTENDANCE SUMMARY
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(
                          'Present',
                          '$presentCount',
                          Icons.check_circle_outline,
                          const Color(0xFF4D946A),
                          const Color(0xFFE5F0E9),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _summaryCard(
                          'Absent',
                          '$absentCount',
                          Icons.cancel_outlined,
                          const Color(0xFFC56B55),
                          const Color(0xFFFFEAE5),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _summaryCard(
                          'Total',
                          '${filteredEmployees.length}',
                          Icons.people_outline,
                          const Color(0xFF263A35),
                          const Color(0xFFE9EDE9),
                        ),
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

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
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
                    ...filteredEmployees.map(
                      (employee) => _employeeCard(employee),
                    ),

                  const SizedBox(height: 18),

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
                            'Attendance status uses the existing demo employee store. '
                            'Changes are temporary and are not saved as date-wise history.',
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

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
    Color background,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFEDEFEA),
        ),
      ),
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
    );
  }

  Widget _employeeCard(Employee employee) {
    final isPresent =
        employee.attendanceStatus.toLowerCase() == 'present';

    final statusColor = isPresent
        ? const Color(0xFF4D946A)
        : const Color(0xFFC56B55);

    final statusBackground = isPresent
        ? const Color(0xFFE5F0E9)
        : const Color(0xFFFFEAE5);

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
                  employee.attendanceStatus,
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
          const SizedBox(height: 11),

          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: isPresent
                      ? null
                      : () => updateEmployeeAttendance(
                            employee,
                            'Present',
                          ),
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
                  onPressed: !isPresent
                      ? null
                      : () => updateEmployeeAttendance(
                            employee,
                            'Absent',
                          ),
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
        ],
      ),
    );
  }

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
