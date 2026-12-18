
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/bill_model.dart';
import '../../models/employee_model.dart';
import '../../models/branch_model.dart';
import '../../services/branch_store.dart';

class AdminDashboard extends StatefulWidget {
  final VoidCallback? onPhoneBack;

  const AdminDashboard({
    super.key,
    this.onPhoneBack,
  });

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String selectedBranch = 'All Branches';
  String? activeDetail;

  List<BillModel> savedBills = [];
  bool isLoadingBills = true;

  List<String> get branches => [
        'All Branches',
        ...BranchStore.branches.value.map((branch) => branch.name),
      ];

  // Existing sample expense information.
  // Employee and attendance information is now dynamic.

  final Map<String, Map<String, dynamic>> branchData = {
    'Main Branch': {
      'expenses': 9200.0,
    },
    'Andheri Branch': {
      'expenses': 7600.0,
    },
    'Bandra Branch': {
      'expenses': 6500.0,
    },
    'Powai Branch': {
      'expenses': 5300.0,
    },
  };

  final List<Map<String, dynamic>> dailyExpenseData = [
    {
      'day': 'Monday',
      'Main Branch': 1000.0,
      'Andheri Branch': 800.0,
      'Bandra Branch': 700.0,
      'Powai Branch': 600.0,
    },
    {
      'day': 'Tuesday',
      'Main Branch': 1200.0,
      'Andheri Branch': 1000.0,
      'Bandra Branch': 800.0,
      'Powai Branch': 700.0,
    },
    {
      'day': 'Wednesday',
      'Main Branch': 800.0,
      'Andheri Branch': 700.0,
      'Bandra Branch': 600.0,
      'Powai Branch': 500.0,
    },
    {
      'day': 'Thursday',
      'Main Branch': 1300.0,
      'Andheri Branch': 1100.0,
      'Bandra Branch': 900.0,
      'Powai Branch': 700.0,
    },
    {
      'day': 'Friday',
      'Main Branch': 1500.0,
      'Andheri Branch': 1200.0,
      'Bandra Branch': 1100.0,
      'Powai Branch': 900.0,
    },
    {
      'day': 'Saturday',
      'Main Branch': 1900.0,
      'Andheri Branch': 1500.0,
      'Bandra Branch': 1300.0,
      'Powai Branch': 1000.0,
    },
    {
      'day': 'Sunday',
      'Main Branch': 1500.0,
      'Andheri Branch': 1300.0,
      'Bandra Branch': 1100.0,
      'Powai Branch': 900.0,
    },
  ];

  @override
  void initState() {
    super.initState();

    BranchStore.branches.addListener(_onBranchesChanged);
    EmployeeStore.employees.addListener(_onEmployeesChanged);

    loadDashboardBills();
  }

  @override
  void dispose() {
    BranchStore.branches.removeListener(_onBranchesChanged);
    EmployeeStore.employees.removeListener(_onEmployeesChanged);

    super.dispose();
  }

  // UPDATE DASHBOARD WHEN BRANCHES CHANGE

  void _onBranchesChanged() {
    if (!mounted) return;

    final availableBranches = branches;

    setState(() {
      if (!availableBranches.contains(selectedBranch)) {
        selectedBranch = 'All Branches';
      }
    });
  }

  // UPDATE DASHBOARD WHEN EMPLOYEES CHANGE

  void _onEmployeesChanged() {
    if (!mounted) return;

    setState(() {});
  }

  // LOAD ALL SAVED BILLS

  Future<void> loadDashboardBills() async {
    try {
      final bills = await BillStorage.getBills();

      if (!mounted) return;

      setState(() {
        savedBills = bills;
        isLoadingBills = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingBills = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load saved bills.'),
        ),
      );
    }
  }

  // BRANCH INFORMATION

  BranchModel? getBranchByName(String branchName) {
    for (final branch in BranchStore.branches.value) {
      if (branch.name == branchName) {
        return branch;
      }
    }

    return null;
  }

  // GET DYNAMIC EMPLOYEE AND ATTENDANCE INFORMATION

  Map<String, dynamic> getBranchData(String branchName) {
    final branchEmployees = EmployeeStore.employees.value.where(
      (employee) => employee.branch == branchName,
    ).toList();

    final presentCount = branchEmployees.where(
      (employee) => employee.attendanceStatus == 'Present',
    ).length;

    return {
      'expenses': branchData[branchName]?['expenses'] ?? 0.0,
      'present': presentCount,
      'totalEmployees': branchEmployees.length,
    };
  }

  double _expenseForDay(
    Map<String, dynamic> day,
    String branchName,
  ) {
    return (day[branchName] as num?)?.toDouble() ?? 0.0;
  }

  // BRANCH FILTER

  List<BillModel> get _filteredBills {
    if (selectedBranch == 'All Branches') {
      return savedBills;
    }

    return savedBills
        .where((bill) => bill.branchName == selectedBranch)
        .toList();
  }

  // SALES AND REFUNDS

  double get totalSales {
    return savedBills
        .where((bill) => bill.isSale)
        .fold(0.0, (sum, bill) => sum + bill.grandTotal);
  }

  double get totalRefunds {
    return savedBills
        .where((bill) => bill.isRefund)
        .fold(0.0, (sum, bill) => sum + bill.grandTotal.abs());
  }

  double get netSales => totalSales - totalRefunds;

  double get currentSales {
    return _filteredBills
        .where((bill) => bill.isSale)
        .fold(0.0, (sum, bill) => sum + bill.grandTotal);
  }

  double get currentRefunds {
    return _filteredBills
        .where((bill) => bill.isRefund)
        .fold(0.0, (sum, bill) => sum + bill.grandTotal.abs());
  }

  double get currentNetSales => currentSales - currentRefunds;

  // EXPENSE AND ATTENDANCE TOTALS

  double get currentExpenses {
    if (selectedBranch == 'All Branches') {
      return BranchStore.branches.value.fold(
        0.0,
        (sum, branch) =>
            sum + (getBranchData(branch.name)['expenses'] as double),
      );
    }

    return getBranchData(selectedBranch)['expenses'] as double;
  }

  int get currentPresent {
    if (selectedBranch == 'All Branches') {
      return EmployeeStore.employees.value.where(
        (employee) => employee.attendanceStatus == 'Present',
      ).length;
    }

    return getBranchData(selectedBranch)['present'] as int;
  }

  int get currentEmployees {
    if (selectedBranch == 'All Branches') {
      return EmployeeStore.employees.value.length;
    }

    return getBranchData(selectedBranch)['totalEmployees'] as int;
  }

  Map<String, dynamic> get currentData {
    return getBranchData(selectedBranch);
  }

  // LAST SEVEN DAYS

  List<DateTime> get lastSevenDays {
    final today = DateTime.now();

    return List.generate(
      7,
      (index) => DateTime(
        today.year,
        today.month,
        today.day,
      ).subtract(Duration(days: 6 - index)),
    );
  }

  double _salesForDate(DateTime date) {
    return _filteredBills
        .where((bill) =>
            bill.isSale &&
            DateUtils.isSameDay(bill.createdAt.toLocal(), date))
        .fold(0.0, (sum, bill) => sum + bill.grandTotal);
  }

  double _refundsForDate(DateTime date) {
    return _filteredBills
        .where((bill) =>
            bill.isRefund &&
            DateUtils.isSameDay(bill.createdAt.toLocal(), date))
        .fold(0.0, (sum, bill) => sum + bill.grandTotal.abs());
  }

  List<Map<String, dynamic>> get dailySalesData {
    return lastSevenDays.map((date) {
      return {
        'date': date,
        'day': _weekdayName(date.weekday),
        'sales': _salesForDate(date),
        'refunds': _refundsForDate(date),
      };
    }).toList();
  }

  String _weekdayName(int weekday) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return days[weekday - 1];
  }

  double get weeklySales {
    return lastSevenDays.fold(
      0.0,
      (sum, date) => sum + _salesForDate(date),
    );
  }

  double get weeklyRefunds {
    return lastSevenDays.fold(
      0.0,
      (sum, date) => sum + _refundsForDate(date),
    );
  }

  double get weeklyNetSales => weeklySales - weeklyRefunds;

  // FORMATTING

  String formatCurrency(double amount) {
    return '₹${amount.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ',',
        )}';
  }

  String get currentDate {
    final now = DateTime.now();

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];

    return '${now.day} ${months[now.month - 1]} ${now.year}';
  }

  // DYNAMIC EMPLOYEE LIST

  List<Employee> get _filteredEmployees {
    final allEmployees = EmployeeStore.employees.value;

    if (selectedBranch == 'All Branches') {
      return allEmployees;
    }

    return allEmployees
        .where((employee) => employee.branch == selectedBranch)
        .toList();
  }

  // PHONE BACK BUTTON

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: activeDetail == null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        if (activeDetail != null) {
          setState(() {
            activeDetail = null;
          });
        } else {
          widget.onPhoneBack?.call();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: activeDetail == null
                ? _buildDashboard()
                : _buildDetailView(),
          ),
        ),
      ),
    );
  }

  // MAIN DASHBOARD

  Widget _buildDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildWelcomeSection(),
        const SizedBox(height: 22),
        _buildBranchSelector(),
        const SizedBox(height: 22),
        _buildSectionTitle('Business Overview'),
        const SizedBox(height: 12),
        _buildOverviewCards(),
        const SizedBox(height: 26),
        if (selectedBranch == 'All Branches') ...[
          _buildBranchSalesSection(),
          const SizedBox(height: 26),
        ],
        _buildCashflowChart(),
        const SizedBox(height: 26),
        _buildAttendanceSummary(),
        const SizedBox(height: 20),
        _buildDemoNotice(),
      ],
    );
  }

  Widget _buildWelcomeSection() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Business Overview',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Here is your business performance summary.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    currentDate,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: isLoadingBills ? null : loadDashboardBills,
          tooltip: 'Refresh saved bills',
          icon: const Icon(
            Icons.refresh,
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }

  Widget _buildBranchSelector() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'VIEW BRANCH',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 9),
          DropdownButtonFormField<String>(
            value: branches.contains(selectedBranch)
                ? selectedBranch
                : 'All Branches',
            isExpanded: true,
            decoration: InputDecoration(
              prefixIcon: const Icon(
                Icons.store_outlined,
                color: AppColors.primary,
              ),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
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
                  activeDetail = null;
                });
              }
            },
          ),
          const SizedBox(height: 7),
          const Text(
            'Choose a branch to view its information.',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: AppColors.textPrimary,
      ),
    );
  }

  // OVERVIEW CARDS

  Widget _buildOverviewCards() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _overviewCard(
                title: 'Total Sales',
                value: isLoadingBills
                    ? 'Loading...'
                    : formatCurrency(currentSales),
                icon: Icons.currency_rupee,
                dark: true,
                onTap: () => _openDetail('sales'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _overviewCard(
                title: 'Total Expenses',
                value: formatCurrency(currentExpenses),
                icon: Icons.account_balance_wallet_outlined,
                onTap: () => _openDetail('expenses'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _overviewCard(
                title: 'Employees Present',
                value: '$currentPresent / $currentEmployees',
                icon: Icons.people_outline,
                onTap: () => _openDetail('employees'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _overviewCard(
                title: 'Branches',
                value: selectedBranch == 'All Branches'
                    ? '${BranchStore.branches.value.length}'
                    : '1',
                icon: Icons.store_outlined,
                onTap: () => _openDetail('branches'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _overviewCard(
                title: 'Total Refunds',
                value: isLoadingBills
                    ? 'Loading...'
                    : formatCurrency(currentRefunds),
                icon: Icons.assignment_return_outlined,
                onTap: () => _openDetail('refunds'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _overviewCard(
                title: 'Net Sales',
                value: isLoadingBills
                    ? 'Loading...'
                    : formatCurrency(currentNetSales),
                icon: Icons.trending_up,
                onTap: () => _openDetail('sales'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _overviewCard({
    required String title,
    required String value,
    required IconData icon,
    required VoidCallback onTap,
    bool dark = false,
  }) {
    final foreground = dark ? Colors.white : AppColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          constraints: const BoxConstraints(minHeight: 125),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: dark ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: dark ? null : Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(
                    icon,
                    color: dark ? AppColors.accent : AppColors.primary,
                  ),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 13,
                    color: dark ? Colors.white70 : AppColors.textSecondary,
                  ),
                ],
              ),
              const SizedBox(height: 13),
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  color: dark ? Colors.white70 : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: foreground,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDetail(String detail) {
    setState(() {
      activeDetail = detail;
    });
  }

  // DETAIL SCREENS

  Widget _buildDetailView() {
    String title = '';
    String subtitle = '';

    switch (activeDetail) {
      case 'sales':
        title = 'Sales Summary';
        subtitle = 'Sales and net sales from saved bills.';
        break;
      case 'refunds':
        title = 'Refund Summary';
        subtitle = 'Refund transactions from saved bills.';
        break;
      case 'expenses':
        title = 'Expense Summary';
        subtitle = 'Daily expenses for the selected view.';
        break;
      case 'employees':
        title = 'Employees';
        subtitle = 'Employee attendance for the selected view.';
        break;
      case 'branches':
        title = 'Branch Overview';
        subtitle = 'Sales and attendance across branches.';
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              activeDetail = null;
            });
          },
          borderRadius: BorderRadius.circular(8),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Icon(Icons.arrow_back, color: AppColors.primary),
                SizedBox(width: 8),
                Text(
                  'Back to Dashboard',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        if (activeDetail == 'sales') _buildSalesDetails(),
        if (activeDetail == 'refunds') _buildRefundDetails(),
        if (activeDetail == 'expenses') _buildDailyBreakdown(),
        if (activeDetail == 'employees') _buildEmployeeList(),
        if (activeDetail == 'branches') _buildBranchList(),
        const SizedBox(height: 20),
        _buildDemoNotice(),
      ],
    );
  }

  Widget _buildSalesDetails() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _summaryRow('Total Sales', formatCurrency(currentSales)),
          const SizedBox(height: 13),
          _summaryRow('Total Refunds', formatCurrency(currentRefunds)),
          const Divider(height: 25),
          _summaryRow('Net Sales', formatCurrency(currentNetSales)),
          const SizedBox(height: 22),
          const Text(
            'Sales During the Last 7 Days',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 15),
          ...dailySalesData.map((day) {
            final date = day['date'] as DateTime;
            final amount = day['sales'] as double;

            return Padding(
              padding: const EdgeInsets.only(bottom: 15),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${date.day}/${date.month}/${date.year}',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    formatCurrency(amount),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            );
          }),
          const Divider(height: 20),
          _summaryRow('Last 7 Days Sales', formatCurrency(weeklySales)),
          const SizedBox(height: 10),
          _summaryRow('Last 7 Days Refunds', formatCurrency(weeklyRefunds)),
          const SizedBox(height: 10),
          _summaryRow('Last 7 Days Net Sales', formatCurrency(weeklyNetSales)),
        ],
      ),
    );
  }

  Widget _buildRefundDetails() {
    final refunds = _filteredBills
        .where((bill) => bill.isRefund)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    if (refunds.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(25),
        decoration: _cardDecoration(),
        child: const Column(
          children: [
            Icon(
              Icons.assignment_return_outlined,
              size: 40,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 12),
            Text(
              'No refunds found',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: refunds.map((bill) {
          return ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.highlight,
              child: Icon(
                Icons.assignment_return,
                color: AppColors.primary,
              ),
            ),
            title: Text(
              bill.billNumber,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            subtitle: Text(
              'Original bill: ${bill.originalBillNumber ?? 'Not specified'}\n'
              '${bill.branchName} • ${bill.createdBy}',
              style: const TextStyle(fontSize: 11),
            ),
            isThreeLine: true,
            trailing: Text(
              formatCurrency(bill.grandTotal),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildDailyBreakdown() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Expenses by Day',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 15),
          ...dailyExpenseData.map((day) {
            double amount;

            if (selectedBranch == 'All Branches') {
              amount = BranchStore.branches.value.fold(
                0.0,
                (sum, branch) =>
                    sum + _expenseForDay(day, branch.name),
              );
            } else {
              amount = _expenseForDay(day, selectedBranch);
            }

            return Padding(
              padding: const EdgeInsets.only(bottom: 17),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      day['day'] as String,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    formatCurrency(amount),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            );
          }),
          const Divider(height: 20),
          _summaryRow(
            'Total Expenses',
            formatCurrency(currentExpenses),
          ),
        ],
      ),
    );
  }

  // EMPLOYEE LIST

  Widget _buildEmployeeList() {
    final list = _filteredEmployees;

    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Employee List',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  '${list.length} Employees',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (list.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No employee records available for this branch yet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ...list.map((employee) {
            final isPresent = employee.attendanceStatus == 'Present';

            return ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.highlight,
                child: Text(
                  employee.name.isNotEmpty
                      ? employee.name[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                employee.name,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                employee.branch,
                style: const TextStyle(fontSize: 11),
              ),
              trailing: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: isPresent
                      ? AppColors.success.withValues(alpha: 0.10)
                      : AppColors.warning.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  employee.attendanceStatus,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isPresent
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // BRANCH LIST

  Widget _buildBranchList() {
    final branchList = BranchStore.branches.value;

    if (branchList.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: _cardDecoration(),
        child: const Text(
          'No branches have been added yet.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    return Column(
      children: branchList.map((branch) {
        final data = getBranchData(branch.name);

        final branchBills = savedBills
            .where((bill) =>
                bill.branchId == branch.id ||
                (bill.branchId.isEmpty && bill.branchName == branch.name))
            .toList();

        final sales = branchBills
            .where((bill) => bill.isSale)
            .fold(0.0, (sum, bill) => sum + bill.grandTotal);

        final refunds = branchBills
            .where((bill) => bill.isRefund)
            .fold(0.0, (sum, bill) => sum + bill.grandTotal.abs());

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      branch.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: branch.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                branch.address,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 13),
              _summaryRow('Total Sales', formatCurrency(sales)),
              const SizedBox(height: 9),
              _summaryRow('Total Refunds', formatCurrency(refunds)),
              const SizedBox(height: 9),
              _summaryRow('Net Sales', formatCurrency(sales - refunds)),
              const SizedBox(height: 9),
              _summaryRow(
                'Total Expenses',
                formatCurrency(data['expenses'] as double),
              ),
              const SizedBox(height: 9),
              _summaryRow(
                'Employees Present',
                '${data['present']} / ${data['totalEmployees']}',
              ),
              const SizedBox(height: 9),
              _summaryRow('Phone', branch.phone),
            ],
          ),
        );
      }).toList(),
    );
  }

  // BRANCH-WISE SALES

  Widget _buildBranchSalesSection() {
    final branchSales = BranchStore.branches.value.map((branch) {
      final sales = savedBills
          .where((bill) =>
              (bill.branchId == branch.id ||
                  (bill.branchId.isEmpty &&
                      bill.branchName == branch.name)) &&
              bill.isSale)
          .fold(0.0, (sum, bill) => sum + bill.grandTotal);

      return {
        'name': branch.name,
        'sales': sales,
      };
    }).toList();

    final highestSales = branchSales.fold<double>(
      0,
      (highest, branch) {
        final amount = branch['sales'] as double;
        return amount > highest ? amount : highest;
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Branch-wise Sales'),
        const SizedBox(height: 5),
        const Text(
          'Sales performance based on saved bills.',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            children: branchSales.map((branch) {
              final amount = branch['sales'] as double;
              final progress =
                  highestSales == 0 ? 0.0 : amount / highestSales;

              return Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            branch['name'] as String,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          formatCurrency(amount),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: AppColors.highlight,
                        valueColor: const AlwaysStoppedAnimation(
                          AppColors.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // WEEKLY CASHFLOW CHART

  Widget _buildCashflowChart() {
    final salesTotal = weeklySales;
    final expenseTotal = currentExpenses;
    final maxValue = salesTotal > expenseTotal
        ? salesTotal
        : (expenseTotal > 0 ? expenseTotal : 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Weekly Cashflow vs Expenses'),
        const SizedBox(height: 5),
        const Text(
          'Compare saved bill sales with sample expenses.',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 16,
                children: [
                  _chartLegend('Sales', AppColors.primary),
                  _chartLegend('Expenses', AppColors.accent),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 155,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(7, (index) {
                    final date = lastSevenDays[index];
                    final sales = _salesForDate(date);

                    final expenseDay = dailyExpenseData.firstWhere(
                      (day) => day['day'] == _weekdayName(date.weekday),
                    );

                    double expenses;

                    if (selectedBranch == 'All Branches') {
                      expenses = BranchStore.branches.value.fold(
                        0.0,
                        (sum, branch) =>
                            sum + _expenseForDay(expenseDay, branch.name),
                      );
                    } else {
                      expenses =
                          _expenseForDay(expenseDay, selectedBranch);
                    }

                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _chartBar(
                                  sales / maxValue,
                                  AppColors.primary,
                                ),
                                const SizedBox(width: 3),
                                _chartBar(
                                  expenses / maxValue,
                                  AppColors.accent,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _weekdayName(date.weekday).substring(0, 3),
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
              const Divider(height: 25),
              _summaryRow('Last 7 Days Sales', formatCurrency(salesTotal)),
              const SizedBox(height: 10),
              _summaryRow('Last 7 Days Refunds', formatCurrency(weeklyRefunds)),
              const SizedBox(height: 10),
              _summaryRow('Last 7 Days Net Sales', formatCurrency(weeklyNetSales)),
              const SizedBox(height: 10),
              _summaryRow('Sample Expenses', formatCurrency(expenseTotal)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _chartBar(double value, Color color) {
    return Container(
      width: 8,
      height: (value * 125).clamp(3.0, 125.0).toDouble(),
      decoration: BoxDecoration(
        color: color,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(4),
        ),
      ),
    );
  }

  Widget _chartLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // ATTENDANCE SUMMARY

  Widget _buildAttendanceSummary() {
    final absent = currentEmployees - currentPresent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Attendance Summary'),
        const SizedBox(height: 5),
        const Text(
          'Employee attendance for the selected view.',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 13),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _attendanceCount(
                      'Present',
                      currentPresent,
                      AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _attendanceCount(
                      'Not Present',
                      absent,
                      AppColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: currentEmployees == 0
                      ? 0
                      : currentPresent / currentEmployees,
                  minHeight: 9,
                  backgroundColor: AppColors.highlight,
                  valueColor: const AlwaysStoppedAnimation(
                    AppColors.success,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '$currentPresent out of $currentEmployees employees present',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _attendanceCount(String label, int count, Color color) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // COMMON ROW

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  // DEMO NOTICE

  Widget _buildDemoNotice() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.highlight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 18,
            color: AppColors.primary,
          ),
          SizedBox(width: 9),
          Expanded(
            child: Text(
              'Sales and refund figures are read from bills saved on this '
              'device. Expense figures are sample data. Employee and '
              'attendance counts are read from the shared employee list. '
              'Live multi-branch information will be connected through '
              'the backend.',
              style: TextStyle(
                fontSize: 11,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    );
  }
}
