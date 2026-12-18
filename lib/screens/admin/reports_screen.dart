
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/expense_model.dart';
import '../../models/branch_model.dart';
import '../../services/branch_store.dart';
import '../../services/expense_store.dart';

// ======================================================
// DAILY REPORT MODEL
// ======================================================

class DailyReport {
  final String day;
  final DateTime date;
  final double cashflow;
  final double expenses;

  const DailyReport({
    required this.day,
    required this.date,
    required this.cashflow,
    required this.expenses,
  });
}

// ======================================================
// REPORTS SCREEN
// ======================================================

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String selectedBranch = 'All Branches';

  late DateTime selectedWeekStart;

  bool showAllWeeks = false;

  // ====================================================
  // DYNAMIC BRANCH LIST
  // ====================================================

  List<String> get branches {
    return [
      'All Branches',
      ...BranchStore.branches.value.map((branch) => branch.name),
    ];
  }

  @override
  void initState() {
    super.initState();

    selectedWeekStart = _getMonday(DateTime.now());

    BranchStore.branches.addListener(_onBranchesChanged);
  }

  void _onBranchesChanged() {
    if (!mounted) return;

    setState(() {
      // If a selected branch is no longer available,
      // return the dropdown to All Branches.
      if (!branches.contains(selectedBranch)) {
        selectedBranch = 'All Branches';
      }
    });
  }

  @override
  void dispose() {
    BranchStore.branches.removeListener(_onBranchesChanged);
    super.dispose();
  }

  // ====================================================
  // WEEK HELPERS
  // ====================================================

  DateTime _getMonday(DateTime date) {
    final onlyDate = DateUtils.dateOnly(date);

    return onlyDate.subtract(
      Duration(days: onlyDate.weekday - DateTime.monday),
    );
  }

  DateTime get selectedWeekEnd {
    return selectedWeekStart.add(const Duration(days: 6));
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String get weekLabel {
    return '${_formatDate(selectedWeekStart)}'
        ' - ${_formatDate(selectedWeekEnd)}';
  }

  void changeWeek(int difference) {
    setState(() {
      selectedWeekStart = selectedWeekStart.add(
        Duration(days: difference * 7),
      );
    });
  }

  Future<void> selectWeek() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: selectedWeekStart,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Select a date in the required week',
    );

    if (pickedDate != null && mounted) {
      setState(() {
        selectedWeekStart = _getMonday(pickedDate);
      });
    }
  }

  // ====================================================
  // BRANCH MULTIPLIERS FOR DEMO CASHFLOW ONLY
  // ====================================================

  double get cashflowBranchMultiplier {
    const multipliers = {
      'All Branches': 1.0,
      'Main Branch': 0.40,
      'Andheri Branch': 0.25,
      'Bandra Branch': 0.20,
      'Powai Branch': 0.15,
    };

    // Newly added branches have no demo cashflow multiplier.
    return multipliers[selectedBranch] ?? 0.0;
  }

  // ====================================================
  // FILTER EXPENSES FROM SHARED EXPENSE STORE
  // ====================================================

  List<ExpenseModel> getFilteredExpenses(
    List<ExpenseModel> allExpenses,
  ) {
    return allExpenses.where((expense) {
      if (selectedBranch != 'All Branches' &&
          expense.branch != selectedBranch) {
        return false;
      }

      if (!showAllWeeks) {
        final expenseDate = DateUtils.dateOnly(expense.date);
        final startDate = DateUtils.dateOnly(selectedWeekStart);
        final endDate = DateUtils.dateOnly(selectedWeekEnd);

        if (expenseDate.isBefore(startDate) ||
            expenseDate.isAfter(endDate)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  // ====================================================
  // GENERATE REPORT DATA
  // Expenses come from ExpenseStore.
  // Cashflow remains illustrative demo data.
  // ====================================================

  List<DailyReport> generateReports(
    List<ExpenseModel> allExpenses,
  ) {
    const baseCashflow = [
      12500.0,
      14800.0,
      11200.0,
      16500.0,
      18200.0,
      22000.0,
      19500.0,
    ];

    final filteredExpenses = getFilteredExpenses(allExpenses);

    // Group actual expenses by date.
    final Map<DateTime, double> expenseByDate = {};

    for (final expense in filteredExpenses) {
      final date = DateUtils.dateOnly(expense.date);

      expenseByDate[date] =
          (expenseByDate[date] ?? 0) + expense.amount;
    }

    DateTime rangeStart;
    DateTime rangeEnd;

    if (showAllWeeks) {
      // Use the complete date range available in ExpenseStore.
      if (allExpenses.isNotEmpty) {
        final dates = allExpenses
            .map((expense) => DateUtils.dateOnly(expense.date))
            .toList();

        dates.sort((a, b) => a.compareTo(b));

        rangeStart = dates.first;
        rangeEnd = dates.last;
      } else {
        rangeEnd = DateUtils.dateOnly(DateTime.now());
        rangeStart = rangeEnd.subtract(const Duration(days: 6));
      }
    } else {
      rangeStart = DateUtils.dateOnly(selectedWeekStart);
      rangeEnd = DateUtils.dateOnly(selectedWeekEnd);
    }

    final numberOfDays =
        rangeEnd.difference(rangeStart).inDays + 1;

    return List.generate(numberOfDays, (index) {
      final date = rangeStart.add(Duration(days: index));

      // Demo cashflow calculation.
      final weekStart = _getMonday(date);

      final weekNumber = weekStart
              .difference(DateTime(2026, 1, 5))
              .inDays ~/
          7;

      final weekVariation =
          1.0 + ((weekNumber.abs() % 5) * 0.025);

      final cashVariation =
          1.0 + (((date.weekday + weekNumber.abs()) % 3) * 0.035);

      final cashflow = baseCashflow[date.weekday - 1] *
          cashflowBranchMultiplier *
          weekVariation *
          cashVariation;

      // Actual expense total from ExpenseStore.
      final dailyExpense = expenseByDate[date] ?? 0.0;

      return DailyReport(
        day: showAllWeeks
            ? '${date.day}/${date.month}'
            : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
                [date.weekday - 1],
        date: date,
        cashflow: cashflow,
        expenses: dailyExpense,
      );
    });
  }

  double calculateTotalCashflow(List<DailyReport> reports) {
    return reports.fold<double>(
      0,
      (sum, report) => sum + report.cashflow,
    );
  }

  double calculateTotalExpenses(List<DailyReport> reports) {
    return reports.fold<double>(
      0,
      (sum, report) => sum + report.expenses,
    );
  }

  // ====================================================
  // FORMAT HELPERS
  // ====================================================

  String formatAmount(double amount) {
    final rounded = amount.round();
    final digits = rounded.toString();
    final result = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      result.write(digits[i]);

      final remaining = digits.length - i - 1;

      if (remaining > 0 && remaining % 3 == 0) {
        result.write(',');
      }
    }

    return '₹${result.toString()}';
  }

  // ====================================================
  // CARD DECORATION
  // ====================================================

  BoxDecoration cardDecoration({double radius = 14}) {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.border),
    );
  }

  InputDecoration inputDecoration(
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

  // ====================================================
  // WEEK SELECTOR
  // ====================================================

  Widget _buildWeekSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Date Range',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<String>(
            value: showAllWeeks ? 'All' : 'Choose a Week',
            isExpanded: true,
            decoration: inputDecoration(
              'Select week',
              Icons.calendar_month_outlined,
            ),
            items: const [
              DropdownMenuItem(
                value: 'All',
                child: Text('All'),
              ),
              DropdownMenuItem(
                value: 'Choose a Week',
                child: Text('Choose a Week'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  showAllWeeks = value == 'All';
                });
              }
            },
          ),

          if (!showAllWeeks) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => changeWeek(-1),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(color: AppColors.border),
                    minimumSize: const Size(42, 43),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Icon(Icons.chevron_left),
                ),
                OutlinedButton.icon(
                  onPressed: selectWeek,
                  icon: const Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                  ),
                  label: Text(weekLabel),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 13,
                    ),
                  ),
                ),
                OutlinedButton(
                  onPressed: () => changeWeek(1),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(color: AppColors.border),
                    minimumSize: const Size(42, 43),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ====================================================
  // BRANCH SELECTOR
  // ====================================================

  Widget _buildBranchSelector() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select Branch',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: 320,
            child: DropdownButtonFormField<String>(
              value: selectedBranch,
              isExpanded: true,
              decoration: inputDecoration(
                'Select branch',
                Icons.store_outlined,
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
                  });
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // ====================================================
  // SUMMARY CARDS
  // ====================================================

  Widget _summaryCard({
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  formatAmount(amount),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(List<DailyReport> reports) {
    final totalCashflow = calculateTotalCashflow(reports);
    final totalExpenses = calculateTotalExpenses(reports);
    final netAmount = totalCashflow - totalExpenses;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 850;

        final width = isWide
            ? (constraints.maxWidth - 24) / 3
            : constraints.maxWidth >= 550
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: width,
              child: _summaryCard(
                title: 'Total Cashflow',
                amount: totalCashflow,
                icon: Icons.account_balance_wallet_outlined,
                color: AppColors.primary,
              ),
            ),
            SizedBox(
              width: width,
              child: _summaryCard(
                title: 'Total Expenses',
                amount: totalExpenses,
                icon: Icons.payments_outlined,
                color: AppColors.accent,
              ),
            ),
            SizedBox(
              width: width,
              child: _summaryCard(
                title: 'Net Amount',
                amount: netAmount,
                icon: Icons.account_balance_outlined,
                color: netAmount >= 0
                    ? AppColors.success
                    : AppColors.error,
              ),
            ),
          ],
        );
      },
    );
  }

  // ====================================================
  // CHART LEGEND
  // ====================================================

  Widget _legendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  // ====================================================
  // CASHFLOW VS EXPENSES CHART
  // ====================================================

  Widget _buildWeeklyChart(List<DailyReport> reports) {
    double maxValue = 0;

    for (final report in reports) {
      if (report.cashflow > maxValue) {
        maxValue = report.cashflow;
      }

      if (report.expenses > maxValue) {
        maxValue = report.expenses;
      }
    }

    if (maxValue == 0) maxValue = 1;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            showAllWeeks
                ? 'Cashflow vs Expenses'
                : 'Weekly Cashflow vs Expenses',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            showAllWeeks
                ? 'Daily comparison across all available dates'
                : 'Daily comparison for the selected week',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),

          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _legendItem('Cashflow', AppColors.primary),
              _legendItem('Expenses', AppColors.accent),
            ],
          ),

          const SizedBox(height: 25),

          if (reports.isEmpty)
            const SizedBox(
              height: 150,
              child: Center(
                child: Text('No report data available.'),
              ),
            )
          else
            SizedBox(
              height: 205,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final chartWidth = reports.length * 48.0;

                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SizedBox(
                      width: chartWidth > constraints.maxWidth
                          ? chartWidth
                          : constraints.maxWidth,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: reports.map((report) {
                          final cashHeight =
                              (report.cashflow / maxValue) * 145;

                          final expenseHeight =
                              (report.expenses / maxValue) * 145;

                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Container(
                                          width: 11,
                                          height: cashHeight.clamp(2.0, 145.0),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                              top: Radius.circular(4),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Container(
                                          width: 11,
                                          height: expenseHeight.clamp(2.0, 145.0),
                                          decoration: BoxDecoration(
                                            color: AppColors.accent,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                              top: Radius.circular(4),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  report.day,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
            ),

          const SizedBox(height: 12),
          Divider(color: AppColors.border),
          const SizedBox(height: 8),
          Text(
            'All amounts are shown in Indian Rupees (₹).',
            style: TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ====================================================
  // MAIN BUILD
  // ====================================================

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<ExpenseModel>>(
      valueListenable: ExpenseStore.expenses,
      builder: (context, allExpenses, child) {
        final reports = generateReports(allExpenses);

        return Container(
          color: AppColors.background,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 5),

                Text(
                  'View weekly cashflow and expense performance',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 24),

                // WEEK SELECTION
                _buildWeekSelector(),

                const SizedBox(height: 14),

                // BRANCH SELECTION
                _buildBranchSelector(),

                const SizedBox(height: 22),

                // TOTALS
                _buildSummaryCards(reports),

                const SizedBox(height: 25),

                // CHART
                _buildWeeklyChart(reports),
              ],
            ),
          ),
        );
      },
    );
  }
}
