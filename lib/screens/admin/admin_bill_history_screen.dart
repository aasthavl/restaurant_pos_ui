
import 'package:flutter/material.dart';

import '../../models/bill_model.dart';
import '../../models/branch_model.dart';
import '../../services/branch_store.dart';

class AdminBillHistoryScreen extends StatefulWidget {
  final bool isSuperAdmin;

  const AdminBillHistoryScreen({
    super.key,
    this.isSuperAdmin = false,
  });

  @override
  State<AdminBillHistoryScreen> createState() =>
      _AdminBillHistoryScreenState();
}

class _AdminBillHistoryScreenState
    extends State<AdminBillHistoryScreen> {
  List<BillModel> allBills = [];
  bool isLoading = true;
  String? errorMessage;

  String selectedBranchId = 'all';
  String selectedTransaction = 'All';
  String searchQuery = '';

  DateTime? startDate;
  DateTime? endDate;

  final TextEditingController searchController =
      TextEditingController();

  final Color primaryColor = const Color(0xFF49343F);
  final Color accentColor = const Color(0xFFB87966);
  final Color backgroundColor = const Color(0xFFF7F5F3);

  void _onBranchesChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void initState() {
    super.initState();

    BranchStore.branches.addListener(_onBranchesChanged);
    loadBills();
  }

  @override
  void dispose() {
    BranchStore.branches.removeListener(_onBranchesChanged);
    searchController.dispose();
    super.dispose();
  }

  // LOAD ALL SAVED BILLS - NO 7 DAY LIMIT
  Future<void> loadBills() async {
    try {
      final bills = await BillStorage.getBills();

      if (!mounted) return;

      setState(() {
        allBills = bills;
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load bills. Please try again.';
      });
    }
  }

  // AVAILABLE BRANCHES FROM SHARED BRANCH STORE
  // Historical branches from saved bills are also retained.
  List<Map<String, String>> get branches {
    final branchMap = <String, String>{};

    for (final branch in BranchStore.branches.value) {
      branchMap[branch.id] = branch.name;
    }

    for (final bill in allBills) {
      branchMap.putIfAbsent(
        bill.branchId,
        () => bill.branchName,
      );
    }

    return branchMap.entries
        .map((entry) => {
              'id': entry.key,
              'name': entry.value,
            })
        .toList()
      ..sort((a, b) => a['name']!.compareTo(b['name']!));
  }

  // FILTER BILLS
  List<BillModel> get filteredBills {
    return allBills.where((bill) {
      final matchesBranch = selectedBranchId == 'all' ||
          bill.branchId == selectedBranchId;

      final matchesTransaction =
          selectedTransaction == 'All' ||
              (selectedTransaction == 'Sale' && bill.isSale) ||
              (selectedTransaction == 'Refund' && bill.isRefund);

      final billDate = DateUtils.dateOnly(
        bill.createdAt.toLocal(),
      );

      final matchesStartDate = startDate == null ||
          !billDate.isBefore(DateUtils.dateOnly(startDate!));

      final matchesEndDate = endDate == null ||
          !billDate.isAfter(DateUtils.dateOnly(endDate!));

      final query = searchQuery.trim().toLowerCase();

      final matchesSearch = query.isEmpty ||
          bill.billNumber.toLowerCase().contains(query) ||
          bill.createdBy.toLowerCase().contains(query) ||
          (bill.originalBillNumber ?? '')
              .toLowerCase()
              .contains(query);

      return matchesBranch &&
          matchesTransaction &&
          matchesStartDate &&
          matchesEndDate &&
          matchesSearch;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  double get totalSales {
    return filteredBills
        .where((bill) => bill.isSale)
        .fold(0.0, (sum, bill) => sum + bill.grandTotal);
  }

  double get totalRefunds {
    return filteredBills
        .where((bill) => bill.isRefund)
        .fold(0.0, (sum, bill) => sum + bill.grandTotal);
  }

  double get netSales => totalSales - totalRefunds;

  // HISTORICAL CUSTOMER COPY ELIGIBILITY
  // Applies to Sale bills regardless of their original billing outcome.
  bool canReprintCustomerCopy(BillModel bill) {
    if (!widget.isSuperAdmin || !bill.isSale) {
      return false;
    }

    final age = DateTime.now().difference(bill.createdAt);

    return !age.isNegative &&
        age <= const Duration(hours: 24);
  }

  // CUSTOMER COPY PREVIEW
  void showCustomerCopyPreview(BillModel bill) {
    // Check eligibility again when the user opens the preview.
    if (!canReprintCustomerCopy(bill)) {
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              const Expanded(
                child: Text(
                  'Customer Copy',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Icon(
                Icons.receipt_long,
                color: primaryColor,
              ),
            ],
          ),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    bill.branchName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'CUSTOMER RECEIPT',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Divider(height: 25),

                  detailRow('Bill Number', bill.billNumber),
                  detailRow('Date', formatDate(bill.createdAt)),
                  detailRow('Time', formatTime(bill.createdAt)),
                  detailRow('Branch', bill.branchName),
                  detailRow(
                    'Order Type',
                    bill.orderType == OrderType.dineIn
                        ? 'Dine In'
                        : 'Takeaway',
                  ),

                  const Divider(height: 25),

                  const Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Item',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Qty',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Amount',
                          textAlign: TextAlign.right,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),

                  const Divider(height: 18),

                  ...bill.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Text(item.name),
                          ),
                          Expanded(
                            child: Text(
                              '${item.quantity}',
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              money(item.total),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Divider(height: 25),

                  detailRow('Subtotal', money(bill.subtotal)),
                  detailRow(
                    'Discount',
                    money(bill.discountAmount),
                  ),
                  detailRow(
                    'Grand Total',
                    money(bill.grandTotal),
                    bold: true,
                  ),

                  const Divider(height: 25),

                  const Text(
                    'Thank you for visiting!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                // Check eligibility once more before attempting to print.
                if (!canReprintCustomerCopy(bill)) {
                  Navigator.pop(dialogContext);
                  return;
                }

                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Customer copy preview ready. '
                      'Printer connection is not configured yet.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.print),
              label: const Text('Print Customer Copy'),
            ),
          ],
        );
      },
    );
  }

  // DATE PICKER
  Future<void> chooseDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? startDate : endDate) ??
          DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(
        const Duration(days: 365),
      ),
      helpText: isStart ? 'Select start date' : 'Select end date',
    );

    if (picked == null || !mounted) return;

    setState(() {
      if (isStart) {
        startDate = picked;

        if (endDate != null && endDate!.isBefore(picked)) {
          endDate = picked;
        }
      } else {
        endDate = picked;

        if (startDate != null && startDate!.isAfter(picked)) {
          startDate = picked;
        }
      }
    });
  }

  String formatDate(DateTime date) {
    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  String formatTime(DateTime date) {
    final local = date.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  String money(double amount) => '₹${amount.toStringAsFixed(2)}';

  void clearFilters() {
    setState(() {
      selectedBranchId = 'all';
      selectedTransaction = 'All';
      searchQuery = '';
      searchController.clear();
      startDate = null;
      endDate = null;
    });
  }

  // SUMMARY CARD
  Widget summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Card(
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 25),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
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
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // FILTER SECTION
  Widget buildFilters() {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Search & Filters',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 15),

            TextField(
              controller: searchController,
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search bill number or cashier...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        onPressed: () {
                          searchController.clear();
                          setState(() => searchQuery = '');
                        },
                        icon: const Icon(Icons.close),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
            ),

            const SizedBox(height: 14),

            DropdownButtonFormField<String>(
              value: selectedBranchId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Branch',
                prefixIcon: const Icon(Icons.store_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              items: [
                const DropdownMenuItem(
                  value: 'all',
                  child: Text('All Branches'),
                ),
                ...branches.map(
                  (branch) => DropdownMenuItem(
                    value: branch['id'],
                    child: Text(branch['name']!),
                  ),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedBranchId = value);
                }
              },
            ),

            const SizedBox(height: 14),

            const Text(
              'Transaction Type',
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            Wrap(
              spacing: 8,
              children: ['All', 'Sale', 'Refund'].map((type) {
                final selected = selectedTransaction == type;

                return ChoiceChip(
                  label: Text(type),
                  selected: selected,
                  selectedColor: accentColor.withValues(alpha: 0.2),
                  onSelected: (_) {
                    setState(() => selectedTransaction = type);
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 14),

            const Text(
              'Date Range',
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => chooseDate(isStart: true),
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                      startDate == null
                          ? 'Start Date'
                          : formatDate(startDate!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => chooseDate(isStart: false),
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                      endDate == null
                          ? 'End Date'
                          : formatDate(endDate!),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),

            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: clearFilters,
                icon: const Icon(Icons.refresh, size: 17),
                label: const Text('Clear Filters'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // BILL STATUS
  Widget transactionBadge(BillModel bill) {
    final isRefund = bill.isRefund;

    final color = isRefund
        ? Colors.red.shade700
        : Colors.green.shade700;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isRefund ? 'REFUND' : 'SALE',
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // BILL DETAILS
  void showBillDetails(BillModel bill) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              const Expanded(
                child: Text(
                  'Bill Details',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              transactionBadge(bill),
            ],
          ),
          content: SizedBox(
            width: 450,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  detailRow('Bill Number', bill.billNumber),
                  detailRow('Date', formatDate(bill.createdAt)),
                  detailRow('Time', formatTime(bill.createdAt)),
                  detailRow('Branch', bill.branchName),
                  detailRow('Cashier', bill.createdBy),
                  detailRow(
                    'Order Type',
                    bill.orderType == OrderType.dineIn
                        ? 'Dine In'
                        : 'Takeaway',
                  ),

                  if (bill.isRefund)
                    detailRow(
                      'Original Bill',
                      bill.originalBillNumber ?? 'Not available',
                    ),

                  const Divider(height: 25),

                  const Text(
                    'Items',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 10),

                  ...bill.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${money(item.price)} × ${item.quantity}',
                                  style: const TextStyle(
                                    color: Colors.black54,
                                    fontSize: 12,
                                  ),
                                ),
                                if (item.specialInstructions.isNotEmpty)
                                  Text(
                                    item.specialInstructions,
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            money(item.total),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Divider(height: 25),

                  detailRow('Subtotal', money(bill.subtotal)),
                  detailRow(
                    'Discount',
                    money(bill.discountAmount),
                  ),
                  detailRow(
                    'Total',
                    money(bill.grandTotal),
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            if (canReprintCustomerCopy(bill))
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(dialogContext);
                  showCustomerCopyPreview(bill);
                },
                icon: const Icon(Icons.print_outlined),
                label: const Text('Reprint Customer Copy'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  Widget detailRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: bold ? Colors.black : Colors.black54,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                fontSize: bold ? 16 : 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // BILL CARD
  Widget billCard(BillModel bill) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => showBillDetails(bill),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      bill.billNumber,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                  ),
                  transactionBadge(bill),
                ],
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  const Icon(
                    Icons.store_outlined,
                    size: 16,
                    color: Colors.black54,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      bill.branchName,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              Row(
                children: [
                  const Icon(
                    Icons.person_outline,
                    size: 16,
                    color: Colors.black54,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      bill.createdBy,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 15,
                    color: Colors.black54,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${formatDate(bill.createdAt)} • '
                    '${formatTime(bill.createdAt)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),

              if (bill.isRefund && bill.originalBillNumber != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Refund for: ${bill.originalBillNumber}',
                  style: TextStyle(
                    color: Colors.red.shade700,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],

              const Divider(height: 22),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${bill.totalQuantity} items',
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Text(
                    money(bill.grandTotal),
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right,
                    color: Colors.black45,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // MAIN SCREEN
  @override
  Widget build(BuildContext context) {
    final bills = filteredBills;

    return Scaffold(
      backgroundColor: backgroundColor,
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 45,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 12),
                      Text(errorMessage!),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          setState(() => isLoading = true);
                          loadBills();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: loadBills,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        widget.isSuperAdmin
                            ? 'Super Admin Bill History'
                            : 'All Branch Transactions',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'View and monitor saved sales and refunds.',
                        style: TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          summaryCard(
                            'Total Bills',
                            '${bills.length}',
                            Icons.receipt_long_outlined,
                            primaryColor,
                          ),
                          summaryCard(
                            'Sales',
                            money(totalSales),
                            Icons.trending_up,
                            Colors.green.shade700,
                          ),
                        ],
                      ),

                      Row(
                        children: [
                          summaryCard(
                            'Refunds',
                            money(totalRefunds),
                            Icons.assignment_return_outlined,
                            Colors.red.shade700,
                          ),
                          summaryCard(
                            'Net Sales',
                            money(netSales),
                            Icons.currency_rupee,
                            accentColor,
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      buildFilters(),

                      const SizedBox(height: 18),

                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Transaction History',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            '${bills.length} records',
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      if (bills.isEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(30),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 48,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No transactions found',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Try changing your search or filters.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ...bills.map(billCard),

                      const SizedBox(height: 20),
                    ],
                  ),
                ),
    );
  }
}
