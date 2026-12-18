
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/expense_model.dart';
import '../../services/expense_store.dart';
import '../../services/branch_store.dart';
import '../../services/audit_log_store.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ExpensesScreenState createState() => ExpensesScreenState();
}

class ExpensesScreenState extends State<ExpensesScreen> {
  String selectedBranch = 'All Branches';
  String selectedSort = 'Newest First';

  String? openedCategory;
  bool showingRecords = false;

  List<String> get branches {
    final branchNames = <String>{};

    for (final branch in BranchStore.branches.value) {
      branchNames.add(branch.name);
    }

    for (final expense in ExpenseStore.expenses.value) {
      branchNames.add(expense.branch);
    }

    final sortedBranches = branchNames.toList()..sort();

    return ['All Branches', ...sortedBranches];
  }

  final List<String> categories = [
    'Rent',
    'Electricity',
    'Water',
    'Staff Expenses',
    'Maintenance',
    'Raw Materials',
    'Packaging',
    'Transportation',
    'Other',
  ];

  final List<String> sortOptions = [
    'Newest First',
    'Oldest First',
  ];

  @override
  void initState() {
    super.initState();

    ExpenseStore.expenses.addListener(refreshScreen);
    BranchStore.branches.addListener(refreshScreen);
  }

  void refreshScreen() {
    if (!mounted) return;

    setState(() {
      if (!branches.contains(selectedBranch)) {
        selectedBranch = 'All Branches';
      }
    });
  }

  @override
  void dispose() {
    ExpenseStore.expenses.removeListener(refreshScreen);
    BranchStore.branches.removeListener(refreshScreen);
    super.dispose();
  }

  bool handleInternalBack() {
    if (openedCategory != null || showingRecords) {
      setState(() {
        openedCategory = null;
        showingRecords = false;
      });
      return true;
    }

    return false;
  }

  List<ExpenseModel> get allExpenses => ExpenseStore.expenses.value;

  List<ExpenseModel> get branchExpenses {
    return allExpenses.where((expense) {
      return selectedBranch == 'All Branches' ||
          expense.branch == selectedBranch;
    }).toList();
  }

  List<ExpenseModel> get recordsExpenses {
    final result = List<ExpenseModel>.from(branchExpenses);
    _sortExpenses(result);
    return result;
  }

  List<ExpenseModel> get categoryExpenses {
    final result = branchExpenses
        .where((expense) => expense.category == openedCategory)
        .toList();

    _sortExpenses(result);
    return result;
  }

  void _sortExpenses(List<ExpenseModel> expenses) {
    if (selectedSort == 'Oldest First') {
      expenses.sort((a, b) => a.date.compareTo(b.date));
    } else {
      expenses.sort((a, b) => b.date.compareTo(a.date));
    }
  }

  double get totalExpensesTillToday {
    final today = DateUtils.dateOnly(DateTime.now());

    return branchExpenses.where((expense) {
      return !DateUtils.dateOnly(expense.date).isAfter(today);
    }).fold<double>(0, (sum, expense) => sum + expense.amount);
  }

  double get monthlyExpenses {
    final now = DateTime.now();

    return branchExpenses.where((expense) {
      return expense.date.month == now.month &&
          expense.date.year == now.year;
    }).fold<double>(0, (sum, expense) => sum + expense.amount);
  }

  double get categoryTotal {
    return categoryExpenses.fold<double>(
      0,
      (sum, expense) => sum + expense.amount,
    );
  }

  String formatAmount(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  // Details saved in the Audit Logs.
  String expenseDetails(ExpenseModel expense) {
    return 'Expense ID: ${expense.id}\n'
        'Branch: ${expense.branch}\n'
        'Category: ${expense.category}\n'
        'Amount: ${formatAmount(expense.amount)}\n'
        'Date: ${formatDate(expense.date)}';
  }

  void showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : AppColors.primary,
      ),
    );
  }

  void openCategory(String category) {
    setState(() {
      openedCategory = category;
      showingRecords = false;
      selectedSort = 'Newest First';
    });
  }

  void openRecords() {
    setState(() {
      showingRecords = true;
      openedCategory = null;
      selectedSort = 'Newest First';
    });
  }

  void closeCategory() {
    setState(() {
      openedCategory = null;
    });
  }

  void closeRecords() {
    setState(() {
      showingRecords = false;
    });
  }

  Future<void> showAddExpenseDialog() async {
    final availableBranches =
        branches.where((b) => b != 'All Branches').toList();

    if (availableBranches.isEmpty) {
      showMessage(
        'Please add a branch before adding an expense.',
        error: true,
      );
      return;
    }

    final initialBranch =
        selectedBranch != 'All Branches' &&
                availableBranches.contains(selectedBranch)
            ? selectedBranch
            : availableBranches.first;

    final expense = await showDialog<ExpenseModel>(
      context: context,
      builder: (_) => ExpenseFormDialog(
        branches: availableBranches,
        categories: categories,
        initialBranch: initialBranch,
      ),
    );

    if (expense == null || !mounted) return;

    try {
      ExpenseStore.addExpense(expense);

      // Record the expense in Audit Logs after it is saved.
      AuditLogStore.record(
        action: 'Expense Added',
        entity: 'Expense',
        entityId: expense.id,
        oldValue: 'N/A',
        newValue: expenseDetails(expense),
      );

      showMessage('Expense added successfully.');
    } catch (_) {
      showMessage(
        'Unable to add expense. Please try again.',
        error: true,
      );
    }
  }

  Future<void> editExpense(ExpenseModel oldExpense) async {
    final availableBranches =
        branches.where((b) => b != 'All Branches').toList();

    if (availableBranches.isEmpty) {
      showMessage(
        'Please add a branch before editing an expense.',
        error: true,
      );
      return;
    }

    final initialBranch = availableBranches.contains(oldExpense.branch)
        ? oldExpense.branch
        : availableBranches.first;

    final updatedExpense = await showDialog<ExpenseModel>(
      context: context,
      builder: (_) => ExpenseFormDialog(
        branches: availableBranches,
        categories: categories,
        initialBranch: initialBranch,
        expense: oldExpense,
      ),
    );

    if (updatedExpense == null || !mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Confirm Expense Changes',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading('Existing Values'),
                _comparisonRow('Branch', oldExpense.branch),
                _comparisonRow('Category', oldExpense.category),
                _comparisonRow(
                  'Amount',
                  formatAmount(oldExpense.amount),
                ),
                _comparisonRow('Date', formatDate(oldExpense.date)),
                const Divider(height: 25),
                _sectionHeading('New Values'),
                _comparisonRow('Branch', updatedExpense.branch),
                _comparisonRow('Category', updatedExpense.category),
                _comparisonRow(
                  'Amount',
                  formatAmount(updatedExpense.amount),
                ),
                _comparisonRow(
                  'Date',
                  formatDate(updatedExpense.date),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Confirm Changes'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      ExpenseStore.updateExpense(updatedExpense);

      // Record the change in Audit Logs after the update succeeds.
      AuditLogStore.record(
        action: 'Expense Updated',
        entity: 'Expense',
        entityId: updatedExpense.id,
        oldValue: expenseDetails(oldExpense),
        newValue: expenseDetails(updatedExpense),
      );

      showMessage('Expense updated successfully.');
    } catch (_) {
      showMessage(
        'Unable to update expense. Please try again.',
        error: true,
      );
    }
  }

  Widget _sectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.primary,
          fontSize: 13,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _comparisonRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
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
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration inputDecoration(String hint, IconData icon) {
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

  BoxDecoration cardDecoration({double radius = 14}) {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.border),
    );
  }

  Widget _summaryCard({
    required String title,
    required String amount,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: iconColor, size: 23),
          ),
          const SizedBox(width: 14),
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
                  amount,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.primary,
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

  Widget _buildSummaryCards() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 650;
        final width = isWide
            ? (constraints.maxWidth - 14) / 2
            : constraints.maxWidth;

        return Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            SizedBox(
              width: width,
              child: _summaryCard(
                title: 'Total Expenses Till Today',
                amount: formatAmount(totalExpensesTillToday),
                icon: Icons.account_balance_wallet_outlined,
                iconColor: AppColors.primary,
              ),
            ),
            SizedBox(
              width: width,
              child: _summaryCard(
                title: 'Current Month Expenses',
                amount: formatAmount(monthlyExpenses),
                icon: Icons.calendar_month_outlined,
                iconColor: AppColors.accent,
              ),
            ),
          ],
        );
      },
    );
  }

  IconData categoryIcon(String category) {
    switch (category) {
      case 'Rent':
        return Icons.home_work_outlined;
      case 'Electricity':
        return Icons.bolt_outlined;
      case 'Water':
        return Icons.water_drop_outlined;
      case 'Staff Expenses':
        return Icons.groups_outlined;
      case 'Maintenance':
        return Icons.build_outlined;
      case 'Raw Materials':
        return Icons.inventory_2_outlined;
      case 'Packaging':
        return Icons.shopping_bag_outlined;
      case 'Transportation':
        return Icons.local_shipping_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  Color categoryColor(String category) {
    switch (category) {
      case 'Rent':
        return const Color(0xFF806A9B);
      case 'Electricity':
        return const Color(0xFFD58B60);
      case 'Water':
        return const Color(0xFF5D91A5);
      case 'Staff Expenses':
        return const Color(0xFF648A70);
      case 'Maintenance':
        return const Color(0xFFB47B55);
      case 'Raw Materials':
        return const Color(0xFF87965D);
      case 'Packaging':
        return const Color(0xFF9B7890);
      case 'Transportation':
        return const Color(0xFF66859C);
      default:
        return AppColors.primary;
    }
  }

  double categoryAmount(String category) {
    return branchExpenses
        .where((expense) => expense.category == category)
        .fold<double>(
          0,
          (sum, expense) => sum + expense.amount,
        );
  }

  int categoryCount(String category) {
    return branchExpenses
        .where((expense) => expense.category == category)
        .length;
  }

  Widget _buildCategories() {
    final maxAmount = categories
        .map(categoryAmount)
        .fold<double>(0, (previous, amount) {
      return amount > previous ? amount : previous;
    });

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Expense Categories',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Select a category to view its expense records.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 19),
          ...categories.map((category) {
            final color = categoryColor(category);
            final amount = categoryAmount(category);
            final count = categoryCount(category);
            final progress =
                maxAmount == 0 ? 0.0 : amount / maxAmount;

            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => openCategory(category),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 7,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 39,
                        height: 39,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          categoryIcon(category),
                          color: color,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    category,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  formatAmount(amount),
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 7,
                                backgroundColor: AppColors.highlight,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(color),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '$count ${count == 1 ? 'record' : 'records'}',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right,
                        color: AppColors.textSecondary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildExpenseRecordsTile() {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: openRecords,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(19),
          decoration: cardDecoration(),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Expense Records',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${branchExpenses.length} records • View and manage all expenses',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                size: 17,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpenseCard(ExpenseModel expense) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(16),
      decoration: cardDecoration(radius: 14),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: categoryColor(expense.category)
                  .withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              categoryIcon(expense.category),
              color: categoryColor(expense.category),
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.category,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  expense.branch,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatDate(expense.date)}  •  ${expense.id}',
                  style: TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatAmount(expense.amount),
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Expense actions',
                padding: EdgeInsets.zero,
                onSelected: (value) {
                  if (value == 'edit') editExpense(expense);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18),
                        SizedBox(width: 9),
                        Text('Edit Expense'),
                      ],
                    ),
                  ),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Icon(
                    Icons.more_horiz,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(30),
      decoration: cardDecoration(),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 42,
            color: AppColors.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainScreen() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Expense Management',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Manage and monitor your branch expenses',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              onPressed: showAddExpenseDialog,
              icon: const Icon(Icons.add, size: 19),
              label: const Text('Add Expense'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 23),
        _buildSummaryCards(),
        const SizedBox(height: 28),
        _buildCategories(),
        const SizedBox(height: 20),
        _buildExpenseRecordsTile(),
      ],
    );
  }

  Widget _buildBackHeader({
    required String title,
    required String subtitle,
    required VoidCallback onBack,
  }) {
    return Row(
      children: [
        IconButton(
          onPressed: onBack,
          tooltip: 'Back to Expense Management',
          icon: const Icon(Icons.arrow_back),
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.primary,
            side: BorderSide(color: AppColors.border),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBranchFilter() {
    return SizedBox(
      width: 250,
      child: DropdownButtonFormField<String>(
        value: selectedBranch,
        isExpanded: true,
        decoration: inputDecoration(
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
            setState(() => selectedBranch = value);
          }
        },
      ),
    );
  }

  Widget _buildSortFilter() {
    return SizedBox(
      width: 210,
      child: DropdownButtonFormField<String>(
        value: selectedSort,
        isExpanded: true,
        decoration: inputDecoration(
          'Sort expenses',
          Icons.sort,
        ),
        items: sortOptions.map((sort) {
          return DropdownMenuItem(
            value: sort,
            child: Text(sort),
          );
        }).toList(),
        onChanged: (value) {
          if (value != null) {
            setState(() => selectedSort = value);
          }
        },
      ),
    );
  }

  Widget _buildRecordsScreen() {
    final expenses = recordsExpenses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildBackHeader(
          title: 'Expense Records',
          subtitle: 'View and manage all recorded expenses',
          onBack: closeRecords,
        ),
        const SizedBox(height: 22),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _buildBranchFilter(),
            _buildSortFilter(),
          ],
        ),
        const SizedBox(height: 17),
        Text(
          '${expenses.length} expense records',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        if (expenses.isEmpty)
          _buildEmptyState(
            title: 'No expenses found',
            subtitle:
                'No expense records are available for the selected branch.',
          )
        else
          ...expenses.map(_buildExpenseCard),
      ],
    );
  }

  Widget _buildCategoryScreen() {
    final expenses = categoryExpenses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildBackHeader(
          title: openedCategory!,
          subtitle: 'Expense records for this category',
          onBack: closeCategory,
        ),
        const SizedBox(height: 22),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(19),
          decoration: cardDecoration(),
          child: Row(
            children: [
              Container(
                width: 49,
                height: 49,
                decoration: BoxDecoration(
                  color: categoryColor(openedCategory!)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  categoryIcon(openedCategory!),
                  color: categoryColor(openedCategory!),
                  size: 25,
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total ${openedCategory!} Expenses',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      formatAmount(categoryTotal),
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${expenses.length} ${expenses.length == 1 ? 'record' : 'records'}',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 25),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Expense Records',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            _buildSortFilter(),
          ],
        ),
        const SizedBox(height: 14),
        if (expenses.isEmpty)
          _buildEmptyState(
            title: 'No $openedCategory expenses yet',
            subtitle:
                'Expenses added under this category will appear here.',
          )
        else
          ...expenses.map(_buildExpenseCard),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: showingRecords
            ? _buildRecordsScreen()
            : openedCategory != null
                ? _buildCategoryScreen()
                : _buildMainScreen(),
      ),
    );
  }
}

// ======================================================
// ADD / EDIT EXPENSE DIALOG
// ======================================================

class ExpenseFormDialog extends StatefulWidget {
  final List<String> branches;
  final List<String> categories;
  final String initialBranch;
  final ExpenseModel? expense;

  const ExpenseFormDialog({
    super.key,
    required this.branches,
    required this.categories,
    required this.initialBranch,
    this.expense,
  });

  @override
  State<ExpenseFormDialog> createState() =>
      _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<ExpenseFormDialog> {
  final formKey = GlobalKey<FormState>();

  late final TextEditingController amountController;

  late String selectedBranch;
  late String selectedCategory;
  late DateTime selectedDate;

  bool get isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();

    final expense = widget.expense;

    amountController = TextEditingController(
      text: expense == null ? '' : expense.amount.toStringAsFixed(2),
    );

    selectedBranch = widget.branches.contains(
      expense?.branch ?? widget.initialBranch,
    )
        ? expense?.branch ?? widget.initialBranch
        : widget.initialBranch;

    selectedCategory = expense?.category ?? widget.categories.first;
    selectedDate = expense?.date ?? DateUtils.dateOnly(DateTime.now());
  }

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  InputDecoration inputDecoration(String hint, IconData icon) {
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

  Widget dialogLabel(String label) {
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

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  Future<void> selectExpenseDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Select Expense Date',
    );

    if (picked != null && mounted) {
      setState(() {
        selectedDate = DateUtils.dateOnly(picked);
      });
    }
  }

  void saveExpense() {
    if (!formKey.currentState!.validate()) return;

    final amount = double.tryParse(amountController.text.trim());

    if (amount == null || amount <= 0) return;

    final expense = ExpenseModel(
      id: widget.expense?.id ??
          'EXP${DateTime.now().microsecondsSinceEpoch}',
      branch: selectedBranch,
      category: selectedCategory,
      amount: amount,
      date: selectedDate,
    );

    Navigator.pop(context, expense);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: Text(
        isEditing ? 'Edit Expense' : 'Add Expense',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                dialogLabel('Branch'),
                DropdownButtonFormField<String>(
                  value: selectedBranch,
                  isExpanded: true,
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
                      setState(() => selectedBranch = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                dialogLabel('Amount'),
                TextFormField(
                  controller: amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: inputDecoration(
                    'Enter amount',
                    Icons.currency_rupee,
                  ),
                  validator: (value) {
                    final amount =
                        double.tryParse(value?.trim() ?? '');

                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter an amount.';
                    }

                    if (amount == null || amount <= 0) {
                      return 'Enter an amount greater than zero.';
                    }

                    return null;
                  },
                ),
                const SizedBox(height: 16),
                dialogLabel('Date'),
                InkWell(
                  onTap: selectExpenseDate,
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
                            formatDate(selectedDate),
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
                const SizedBox(height: 16),
                dialogLabel('Category'),
                DropdownButtonFormField<String>(
                  value: selectedCategory,
                  isExpanded: true,
                  decoration: inputDecoration(
                    'Select category',
                    Icons.category_outlined,
                  ),
                  items: widget.categories.map((category) {
                    return DropdownMenuItem(
                      value: category,
                      child: Text(category),
                    );
                  }).toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedCategory = value);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: saveExpense,
          child: Text(isEditing ? 'Continue' : 'Add Expense'),
        ),
      ],
    );
  }
}
