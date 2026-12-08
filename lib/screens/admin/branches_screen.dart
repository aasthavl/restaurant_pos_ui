
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/bill_model.dart';

class BranchesScreen extends StatefulWidget {
  const BranchesScreen({super.key});

  @override
  State<BranchesScreen> createState() => _BranchesScreenState();
}

class _BranchesScreenState extends State<BranchesScreen> {
  String selectedPeriod = 'Today';
  int selectedTab = 0;

  // Saved bills shared with Cashier and Admin Bill History.
  List<BillModel> savedBills = [];
  bool isLoadingBills = true;

  final List<Map<String, dynamic>> branches = [
    {
      'id': 'main_branch',
      'name': 'Main Branch',
      'location': 'Mumbai',
      'code': 'BR001',
      'sales': 28500.0,
      'expenses': 9200.0,
      'orders': 86,
      'employees': 6,
      'present': 5,
      'color': const Color(0xFF263A35),
      'manager': 'Branch Manager',
      'phone': '+91 98765 43210',
    },
    {
      'id': 'andheri_branch',
      'name': 'Andheri Branch',
      'location': 'Andheri, Mumbai',
      'code': 'BR002',
      'sales': 22400.0,
      'expenses': 7600.0,
      'orders': 68,
      'employees': 5,
      'present': 4,
      'color': const Color(0xFFD58B60),
      'manager': 'Branch Manager',
      'phone': '+91 98765 43211',
    },
    {
      'id': 'bandra_branch',
      'name': 'Bandra Branch',
      'location': 'Bandra, Mumbai',
      'code': 'BR003',
      'sales': 31600.0,
      'expenses': 6500.0,
      'orders': 94,
      'employees': 6,
      'present': 5,
      'color': const Color(0xFF789080),
      'manager': 'Branch Manager',
      'phone': '+91 98765 43212',
    },
    {
      'id': 'powai_branch',
      'name': 'Powai Branch',
      'location': 'Powai, Mumbai',
      'code': 'BR004',
      'sales': 18900.0,
      'expenses': 5300.0,
      'orders': 57,
      'employees': 5,
      'present': 4,
      'color': const Color(0xFF8B7868),
      'manager': 'Branch Manager',
      'phone': '+91 98765 43213',
    },
  ];

  final List<Map<String, dynamic>> weeklySales = [
    {'day': 'Mon', 'amount': 12500.0},
    {'day': 'Tue', 'amount': 16800.0},
    {'day': 'Wed', 'amount': 14200.0},
    {'day': 'Thu', 'amount': 21000.0},
    {'day': 'Fri', 'amount': 18500.0},
    {'day': 'Sat', 'amount': 26500.0},
    {'day': 'Sun', 'amount': 22500.0},
  ];

  @override
  void initState() {
    super.initState();
    loadSavedBills();
  }

  // Load the same saved bill collection used by the other history screens.
  Future<void> loadSavedBills() async {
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
    }
  }

  bool get isAllBranches => selectedTab == 0;

  double get totalSales => branches.fold(
        0,
        (sum, branch) => sum + (branch['sales'] as double),
      );

  double get totalExpenses => branches.fold(
        0,
        (sum, branch) => sum + (branch['expenses'] as double),
      );

  int get totalOrders => branches.fold(
        0,
        (sum, branch) => sum + (branch['orders'] as int),
      );

  int get totalEmployees => branches.fold(
        0,
        (sum, branch) => sum + (branch['employees'] as int),
      );

  int get totalPresent => branches.fold(
        0,
        (sum, branch) => sum + (branch['present'] as int),
      );

  Map<String, dynamic> get selectedBranch => branches[selectedTab - 1];

  double get displayedSales =>
      isAllBranches ? totalSales : selectedBranch['sales'];

  double get displayedExpenses =>
      isAllBranches ? totalExpenses : selectedBranch['expenses'];

  int get displayedOrders =>
      isAllBranches ? totalOrders : selectedBranch['orders'];

  int get displayedEmployees =>
      isAllBranches ? totalEmployees : selectedBranch['employees'];

  int get displayedPresent =>
      isAllBranches ? totalPresent : selectedBranch['present'];

  String get displayedTitle =>
      isAllBranches ? 'All Branches' : selectedBranch['name'];

  // Only show bills belonging to the selected branch.
  List<BillModel> get selectedBranchBills {
    if (isAllBranches) return [];

    final branchId = selectedBranch['id'];

    return savedBills
        .where((bill) => bill.branchId == branchId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  void selectBranch(int index) {
  setState(() {
    selectedTab = index;
  });

  if (index != 0) {
    loadSavedBills();
  }
}

  String currency(double amount) => '₹${amount.toStringAsFixed(0)}';

  String formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    return '$day/$month/$year';
  }

  String formatTime(DateTime date) {
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAF7),
      body: SafeArea(
        child: selectedTab == 0
            ? _buildAllBranches()
            : _buildBranchDetails(),
      ),
    );
  }

  // =========================================================
  // ALL BRANCHES OVERVIEW
  // =========================================================

  Widget _buildAllBranches() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            'Branches',
            'Manage and monitor all your branches',
          ),
          const SizedBox(height: 24),
          _buildPeriodSelector(),
          const SizedBox(height: 22),
          _buildSectionTitle('Business Overview'),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.55,
            children: [
              _buildMetricCard(
                'Total Sales',
                currency(totalSales),
                Icons.trending_up,
                const Color(0xFF263A35),
              ),
              _buildMetricCard(
                'Total Expenses',
                currency(totalExpenses),
                Icons.receipt_long_outlined,
                const Color(0xFFD58B60),
              ),
              _buildMetricCard(
                'Total Orders',
                '$totalOrders',
                Icons.shopping_bag_outlined,
                const Color(0xFF789080),
              ),
              _buildMetricCard(
                'Employees Present',
                '$totalPresent / $totalEmployees',
                Icons.people_outline,
                const Color(0xFF8B7868),
              ),
            ],
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSectionTitle('Your Branches'),
              Text(
                '${branches.length} Branches',
                style: const TextStyle(
                  color: Color(0xFF7B817D),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...List.generate(
            branches.length,
            (index) => _buildBranchCard(index),
          ),
          const SizedBox(height: 22),
          _buildSectionTitle('Branch Performance'),
          const SizedBox(height: 12),
          _buildPerformanceCard(),
          const SizedBox(height: 22),
          _buildDemoNotice(),
        ],
      ),
    );
  }

  // =========================================================
  // INDIVIDUAL BRANCH DASHBOARD
  // =========================================================

  Widget _buildBranchDetails() {
    final branch = selectedBranch;
    final color = branch['color'] as Color;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => selectBranch(0),
                icon: const Icon(Icons.arrow_back),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Branch Details',
                      style: TextStyle(
                        color: Color(0xFF858B87),
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      branch['name'],
                      style: const TextStyle(
                        color: Color(0xFF263A35),
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              _buildBranchStatus(),
            ],
          ),
          const SizedBox(height: 22),
          _buildBranchInfoCard(branch, color),
          const SizedBox(height: 22),
          _buildPeriodSelector(),
          const SizedBox(height: 22),
          _buildSectionTitle('Branch Overview'),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.55,
            children: [
              _buildMetricCard(
                'Total Sales',
                currency(displayedSales),
                Icons.trending_up,
                const Color(0xFF263A35),
              ),
              _buildMetricCard(
                'Expenses',
                currency(displayedExpenses),
                Icons.receipt_long_outlined,
                const Color(0xFFD58B60),
              ),
              _buildMetricCard(
                'Orders',
                '$displayedOrders',
                Icons.shopping_bag_outlined,
                const Color(0xFF789080),
              ),
              _buildMetricCard(
                'Attendance',
                '$displayedPresent / $displayedEmployees',
                Icons.people_outline,
                const Color(0xFF8B7868),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildSectionTitle('Branch Information'),
          const SizedBox(height: 12),
          _buildInformationCard(branch),
          const SizedBox(height: 24),
          _buildSectionTitle('Branch Sales Trend'),
          const SizedBox(height: 12),
          _buildSalesChart(branch['sales'] as double),
          const SizedBox(height: 24),

          // Actual saved bill records for this branch.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSectionTitle('Branch Bill History'),
              IconButton(
                onPressed: loadSavedBills,
                tooltip: 'Refresh bill history',
                icon: const Icon(
                  Icons.refresh,
                  color: Color(0xFF263A35),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildBillHistory(),
          const SizedBox(height: 24),
          _buildSectionTitle('Branch Reports'),
          const SizedBox(height: 12),
          _buildReportsCard(branch),
          const SizedBox(height: 20),
          _buildDemoNotice(),
        ],
      ),
    );
  }

  // =========================================================
  // HEADER
  // =========================================================

  Widget _buildHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.bold,
            color: Color(0xFF263A35),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF858B87),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: Color(0xFF263A35),
      ),
    );
  }

  // =========================================================
  // PERIOD SELECTOR
  // =========================================================

  Widget _buildPeriodSelector() {
    final periods = ['Today', 'Week', 'Month'];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFE9EDE9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: periods.map((period) {
          final isSelected = selectedPeriod == period;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedPeriod = period;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF263A35)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  period,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isSelected
                        ? Colors.white
                        : const Color(0xFF65716A),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // =========================================================
  // METRIC CARDS
  // =========================================================

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEFEA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF858B87),
                  ),
                ),
              ),
              Icon(icon, color: color, size: 18),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF263A35),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // BRANCH CARDS
  // =========================================================

  Widget _buildBranchCard(int index) {
    final branch = branches[index];
    final color = branch['color'] as Color;

    return GestureDetector(
      onTap: () => selectBranch(index + 1),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFEDEFEA)),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.storefront_outlined,
                    color: color,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        branch['name'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF263A35),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        branch['location'],
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF858B87),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios,
                  size: 15,
                  color: Color(0xFF858B87),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: Color(0xFFEDEFEA)),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _smallBranchStat(
                  'Sales',
                  currency(branch['sales']),
                ),
                _smallBranchStat(
                  'Orders',
                  '${branch['orders']}',
                ),
                _smallBranchStat(
                  'Employees',
                  '${branch['present']}/${branch['employees']}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallBranchStat(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF858B87),
            fontSize: 10,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF263A35),
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  // =========================================================
  // BRANCH PERFORMANCE
  // =========================================================

  Widget _buildPerformanceCard() {
    final highestSales = branches.fold<double>(
      0,
      (highest, branch) =>
          (branch['sales'] as double) > highest
              ? branch['sales'] as double
              : highest,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        children: branches.map((branch) {
          final sales = branch['sales'] as double;
          final progress = highestSales == 0 ? 0.0 : sales / highestSales;

          return Padding(
            padding: const EdgeInsets.only(bottom: 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      branch['name'],
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF263A35),
                      ),
                    ),
                    Text(
                      currency(sales),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF263A35),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: const Color(0xFFE9EDE9),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      branch['color'] as Color,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // =========================================================
  // BRANCH INFORMATION
  // =========================================================

  Widget _buildBranchInfoCard(
    Map<String, dynamic> branch,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            height: 55,
            width: 55,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.storefront_outlined,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  branch['code'],
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  branch['location'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Branch performance overview',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBranchStatus() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE5F0E9),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.circle,
            color: Color(0xFF4D946A),
            size: 8,
          ),
          SizedBox(width: 6),
          Text(
            'Active',
            style: TextStyle(
              color: Color(0xFF4D946A),
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInformationCard(Map<String, dynamic> branch) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _informationRow('Branch ID', branch['code']),
          _informationRow('Branch Name', branch['name']),
          _informationRow('Location', branch['location']),
          _informationRow('Branch Manager', branch['manager']),
          _informationRow('Contact Number', branch['phone']),
          _informationRow(
            'Employees',
            '${branch['employees']}',
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _informationRow(
    String label,
    String value, {
    bool isLast = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF858B87),
                  fontSize: 12,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: Color(0xFF263A35),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (!isLast) ...[
            const SizedBox(height: 12),
            const Divider(
              height: 1,
              color: Color(0xFFEDEFEA),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  // =========================================================
  // SALES CHART
  // =========================================================

  Widget _buildSalesChart(double branchSales) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Weekly Sales',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 145,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: weeklySales.map((item) {
                final amount = item['amount'] as double;
                const maxAmount = 26500.0;
                final height = (amount / maxAmount) * 100;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${(amount / 1000).toStringAsFixed(0)}k',
                          style: const TextStyle(
                            fontSize: 9,
                            color: Color(0xFF858B87),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          height: height,
                          decoration: BoxDecoration(
                            color: const Color(0xFF789080),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          item['day'],
                          style: const TextStyle(
                            fontSize: 9,
                            color: Color(0xFF858B87),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sample weekly sales data for $displayedTitle.',
            style: const TextStyle(
              fontSize: 10,
              color: Color(0xFF858B87),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // BRANCH BILL HISTORY - REAL SAVED BILLS
  // =========================================================

  Widget _buildBillHistory() {
    if (isLoadingBills) {
      return Container(
        padding: const EdgeInsets.all(30),
        decoration: _cardDecoration(),
        child: const Center(
          child: CircularProgressIndicator(
            color: Color(0xFF263A35),
          ),
        ),
      );
    }

    final branchBills = selectedBranchBills;

    if (branchBills.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: _cardDecoration(),
        child: const Column(
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 35,
              color: Color(0xFF9AA39D),
            ),
            SizedBox(height: 10),
            Text(
              'No bills found for this branch',
              style: TextStyle(
                color: Color(0xFF263A35),
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            SizedBox(height: 5),
            Text(
              'Saved bills for this branch will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF858B87),
                fontSize: 11,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: _cardDecoration(),
      child: Column(
        children: branchBills.asMap().entries.map((entry) {
          final index = entry.key;
          final bill = entry.value;

          final isRefund = bill.isRefund;
          final orderType = bill.orderType == OrderType.dineIn
              ? 'Dine In'
              : 'Takeaway';

          final amount = bill.grandTotal.abs();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      height: 40,
                      width: 40,
                      decoration: BoxDecoration(
                        color: isRefund
                            ? const Color(0xFFFFEAE5)
                            : const Color(0xFFE9EDE9),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        isRefund
                            ? Icons.currency_exchange
                            : Icons.receipt_long_outlined,
                        color: isRefund
                            ? const Color(0xFFC56B55)
                            : const Color(0xFF263A35),
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bill.billNumber,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF263A35),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$orderType • ${formatTime(bill.createdAt)}',
                            style: const TextStyle(
                              color: Color(0xFF858B87),
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${formatDate(bill.createdAt)} • ${bill.createdBy}',
                            style: const TextStyle(
                              color: Color(0xFF858B87),
                              fontSize: 10,
                            ),
                          ),
                          if (isRefund &&
                              bill.originalBillNumber != null) ...[
                            const SizedBox(height: 3),
                            Text(
                              'Original Bill: ${bill.originalBillNumber}',
                              style: const TextStyle(
                                color: Color(0xFFC56B55),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${isRefund ? '-' : '+'}${currency(amount)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isRefund
                                ? const Color(0xFFC56B55)
                                : const Color(0xFF263A35),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isRefund
                                ? const Color(0xFFFFEAE5)
                                : const Color(0xFFE5F0E9),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isRefund ? 'Refund' : 'Sale',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                              color: isRefund
                                  ? const Color(0xFFC56B55)
                                  : const Color(0xFF4D946A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (index != branchBills.length - 1)
                const Divider(
                  height: 1,
                  indent: 14,
                  endIndent: 14,
                  color: Color(0xFFEDEFEA),
                ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // =========================================================
  // BRANCH REPORTS
  // =========================================================

  Widget _buildReportsCard(Map<String, dynamic> branch) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _reportRow(
            Icons.bar_chart_rounded,
            'Sales Report',
            'View sales performance',
            () => _showReportDialog(
              'Sales Report',
              'Total sales: ${currency(branch['sales'])}',
            ),
          ),
          const Divider(height: 24, color: Color(0xFFEDEFEA)),
          _reportRow(
            Icons.receipt_long_outlined,
            'Expense Report',
            'View branch expenses',
            () => _showReportDialog(
              'Expense Report',
              'Total expenses: ${currency(branch['expenses'])}',
            ),
          ),
          const Divider(height: 24, color: Color(0xFFEDEFEA)),
          _reportRow(
            Icons.people_outline,
            'Attendance Report',
            'View employee attendance',
            () => _showReportDialog(
              'Attendance Report',
              'Present: ${branch['present']} out of ${branch['employees']} employees',
            ),
          ),
          const Divider(height: 24, color: Color(0xFFEDEFEA)),
          _reportRow(
            Icons.shopping_bag_outlined,
            'Order Report',
            'View order summary',
            () => _showReportDialog(
              'Order Report',
              'Total orders: ${branch['orders']}',
            ),
          ),
        ],
      ),
    );
  }

  Widget _reportRow(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF789080), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF263A35),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF858B87),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios,
            size: 13,
            color: Color(0xFF858B87),
          ),
        ],
      ),
    );
  }

  void _showReportDialog(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'Close',
              style: TextStyle(color: Color(0xFF263A35)),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // DEMO NOTICE
  // =========================================================

  Widget _buildDemoNotice() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF0DFCF)),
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
              'Branch overview figures and sales charts currently use sample data for UI demonstration. Bill History displays saved bills from the app.',
              style: TextStyle(
                color: Color(0xFF80634F),
                fontSize: 11,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================
  // COMMON CARD DECORATION
  // =========================================================

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFEDEFEA)),
    );
  }
}
