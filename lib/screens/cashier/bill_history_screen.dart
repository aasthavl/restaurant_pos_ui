
import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../models/bill_model.dart';

class BillHistoryScreen extends StatefulWidget {
  final String? assignedBranchId;
  final String? loggedInUsername;

  const BillHistoryScreen({
    super.key,
    required this.assignedBranchId,
    this.loggedInUsername,
  });

  @override
  State<BillHistoryScreen> createState() => _BillHistoryScreenState();
}

class _BillHistoryScreenState extends State<BillHistoryScreen> {
  final TextEditingController searchController = TextEditingController();

  String selectedFilter = 'All';
  final List<Map<String, dynamic>> bills = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadSavedBills();
  }

  Future<void> loadSavedBills() async {
    try {
      final branchId = widget.assignedBranchId;

      // A cashier without a valid assigned branch must not see bills
      // belonging to another branch.
      if (branchId == null || branchId.trim().isEmpty) {
        if (!mounted) return;
        setState(() {
          bills.clear();
          isLoading = false;
        });
        return;
      }

      final savedBills = await BillStorage.getBills();
      final now = DateTime.now();

      // Cashier history: only the last 7 days and the assigned branch.
      final recentBills = savedBills.where((bill) {
        final age = now.difference(bill.createdAt);

        return !age.isNegative &&
            age <= const Duration(days: 7) &&
            bill.branchId == branchId;
      }).toList();

      recentBills.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];

      final convertedBills = recentBills.map((bill) {
        final date = bill.createdAt.toLocal();
        final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;

        final time =
            '${hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')} '
            '${date.hour >= 12 ? 'PM' : 'AM'}';

        return <String, dynamic>{
          'number': bill.billNumber,
          'date':
              '${date.day.toString().padLeft(2, '0')} '
              '${months[date.month - 1]} ${date.year}',
          'time': time,
          'createdAt': bill.createdAt,
          'type': bill.orderType == OrderType.dineIn
              ? 'Dine In'
              : 'Takeaway',
          'transaction': bill.transactionType == TransactionType.refund
              ? 'Refund'
              : 'Sale',
          'originalBillNumber': bill.originalBillNumber,
          'branchName': bill.branchName,
          'items': bill.items.map((item) {
            return <String, dynamic>{
              'name': item.name,
              'quantity': item.quantity,
              'price': item.price,
            };
          }).toList(),
          'total': bill.grandTotal,
          'billingOutcome': bill.billingOutcome,
        };
      }).toList();

      if (!mounted) return;

      setState(() {
        bills
          ..clear()
          ..addAll(convertedBills);
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load bill history: $e'),
        ),
      );
    }
  }

  List<Map<String, dynamic>> get filteredBills {
    final query = searchController.text.trim().toLowerCase();

    return bills.where((bill) {
      final matchesSearch =
          bill['number'].toString().toLowerCase().contains(query);

      final matchesFilter = selectedFilter == 'All' ||
          bill['type'] == selectedFilter ||
          bill['transaction'] == selectedFilter;

      return matchesSearch && matchesFilter;
    }).toList();
  }

  // Refund totals are stored as negative amounts.
  // Adding sales and refunds therefore gives net sales.
  double get totalSales {
    return bills.fold<double>(
      0.0,
      (sum, bill) => sum + (bill['total'] as num).toDouble(),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final displayedBills = filteredBills;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildSummaryCards(),
                    const SizedBox(height: 28),
                    _buildSearchAndFilters(),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent Bills',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${displayedBills.length} bills',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (displayedBills.isEmpty)
                      _buildEmptyState()
                    else
                      ...displayedBills.map(_buildBillCard),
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
                'Bill History',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'View your transactions from the last 7 days.',
                style: TextStyle(
                  fontSize: 13,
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
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.receipt_long_rounded,
            color: AppColors.primary,
            size: 25,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCards() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 550;

        final cards = [
          _summaryCard(
            'Total Bills',
            '${bills.length}',
            Icons.receipt_long_rounded,
          ),
          _summaryCard(
            'Net Sales',
            '₹${totalSales.toStringAsFixed(2)}',
            Icons.currency_rupee_rounded,
          ),
        ];

        if (isNarrow) {
          return Column(
            children: [
              cards[0],
              const SizedBox(height: 12),
              cards[1],
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 14),
            Expanded(child: cards[1]),
          ],
        );
      },
    );
  }

  Widget _summaryCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.highlight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    const filters = [
      'All',
      'Dine In',
      'Takeaway',
      'Sale',
      'Refund',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: searchController,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Search by bill number...',
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 15),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: filters.map((filter) {
            final isSelected = selectedFilter == filter;

            return ChoiceChip(
              label: Text(filter),
              selected: isSelected,
              onSelected: (_) {
                setState(() {
                  selectedFilter = filter;
                });
              },
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              side: BorderSide(
                color: isSelected ? AppColors.primary : AppColors.border,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              showCheckmark: false,
            );
          }).toList(),
        ),
      ],
    );
  }

  bool _canReprintCustomerCopy(Map<String, dynamic> bill) {
    final createdAt = bill['createdAt'] as DateTime;
    final age = DateTime.now().difference(createdAt);

    return bill['transaction'] == 'Sale' &&
        !age.isNegative &&
        age <= const Duration(hours: 24);
  }

  Widget _buildBillCard(Map<String, dynamic> bill) {
    final isDineIn = bill['type'] == 'Dine In';
    final isRefund = bill['transaction'] == 'Refund';
    final items = bill['items'] as List<Map<String, dynamic>>;

    final itemCount = items.fold<int>(
      0,
      (sum, item) => sum + (item['quantity'] as int).abs(),
    );

    final canReprint = _canReprintCustomerCopy(bill);

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  bill['number'],
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              _typeBadge(
                bill['type'],
                isDineIn ? AppColors.primary : AppColors.accent,
                isDineIn
                    ? AppColors.highlight
                    : const Color(0xFFFFF0E7),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: _typeBadge(
              bill['transaction'],
              isRefund ? Colors.red.shade700 : Colors.green.shade700,
              isRefund ? Colors.red.shade50 : Colors.green.shade50,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                bill['date'],
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 15),
              const Icon(
                Icons.access_time_rounded,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                bill['time'],
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          if (isRefund && bill['originalBillNumber'] != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Refund for: ${bill['originalBillNumber']}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
          const SizedBox(height: 15),
          Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$itemCount items',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                '₹${(bill['total'] as num).toStringAsFixed(2)}',
                style: TextStyle(
                  color: isRefund ? Colors.red.shade700 : AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _showBillDetails(bill),
              icon: const Icon(Icons.visibility_outlined, size: 17),
              label: const Text('View Bill Details'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          if (canReprint) ...[
            const SizedBox(height: 9),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _showCustomerCopyPreview(bill),
                icon: const Icon(Icons.print_rounded, size: 17),
                label: const Text('Reprint Customer Copy'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _typeBadge(
    String label,
    Color textColor,
    Color backgroundColor,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 45, horizontal: 20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 45,
            color: AppColors.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          const Text(
            'No bills found',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Try changing your search or filter.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  void _showBillDetails(Map<String, dynamic> bill) {
    final items = bill['items'] as List<Map<String, dynamic>>;
    final isRefund = bill['transaction'] == 'Refund';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Bill Details',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _detailRow('Bill Number', bill['number']),
                  _detailRow('Date', bill['date']),
                  _detailRow('Time', bill['time']),
                  _detailRow('Order Type', bill['type']),
                  _detailRow('Transaction', bill['transaction']),
                  _detailRow('Branch', bill['branchName'] ?? '—'),
                  if (isRefund && bill['originalBillNumber'] != null)
                    _detailRow(
                      'Original Bill',
                      bill['originalBillNumber'],
                    ),
                  const Divider(height: 28),
                  const Text(
                    'Ordered Items',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...items.map((item) {
                    final quantity = item['quantity'] as int;
                    final price = (item['price'] as num).toDouble();

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['name'],
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${quantity.abs()} × ₹${price.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '₹${(quantity * price).toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: quantity < 0
                                  ? Colors.red.shade700
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const Divider(height: 25),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Grand Total',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Text(
                        '₹${(bill['total'] as num).toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: isRefund
                              ? Colors.red.shade700
                              : AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showCustomerCopyPreview(Map<String, dynamic> bill) {
    if (!_canReprintCustomerCopy(bill)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Customer copy reprinting is no longer available.',
          ),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        final items = bill['items'] as List<Map<String, dynamic>>;

        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Customer Bill Copy',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: 350,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Center(
                    child: Text(
                      'RESTAURANT POS',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  Text('Bill: ${bill['number']}'),
                  Text('Date: ${bill['date']}'),
                  Text('Time: ${bill['time']}'),
                  const Divider(),
                  ...items.map((item) {
                    final quantity = item['quantity'] as int;
                    final price = (item['price'] as num).toDouble();

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item['name']} × $quantity',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Text(
                            '₹${(quantity * price).toStringAsFixed(2)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    );
                  }),
                  const Divider(),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Grand Total',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        '₹${(bill['total'] as num).toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Center(
                    child: Text(
                      'Thank you for visiting!',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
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
              onPressed: () {
                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Customer copy preview ready. Actual printer connection is not configured yet.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.print_rounded),
              label: const Text('Print Copy'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
