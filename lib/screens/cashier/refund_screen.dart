
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/bill_model.dart';

class RefundScreen extends StatefulWidget {
  const RefundScreen({super.key});

  @override
  State<RefundScreen> createState() => _RefundScreenState();
}

class _RefundScreenState extends State<RefundScreen> {
  bool isLoading = true;
  bool isSaving = false;

  List<BillModel> salesBills = [];
  List<BillModel> allBills = [];

  BillModel? selectedBill;
  List<_RefundLine> refundLines = [];

  @override
  void initState() {
    super.initState();
    loadBills();
  }

  // ======================================================
  // LOAD BILLS - ONLY PREVIOUS 24 HOURS
  // ======================================================

  Future<void> loadBills() async {
    try {
      final savedBills = await BillStorage.getBills();
      final now = DateTime.now();

      final eligibleBills = savedBills.where((bill) {
        if (bill.transactionType != TransactionType.sale) {
          return false;
        }

        final age = now.difference(bill.createdAt);

        return !age.isNegative &&
            age <= const Duration(hours: 24);
      }).toList();

      eligibleBills.sort(
        (a, b) => b.createdAt.compareTo(a.createdAt),
      );

      if (!mounted) return;

      setState(() {
        allBills = savedBills;
        salesBills = eligibleBills;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not load bills: $e'),
        ),
      );
    }
  }

  // ======================================================
  // REFUND ELIGIBILITY
  // ======================================================

  bool get isRefundEligible {
    if (selectedBill == null) return false;

    final age = DateTime.now().difference(
      selectedBill!.createdAt,
    );

    return !age.isNegative &&
        age <= const Duration(hours: 24);
  }

  bool get hasRefundableItems {
    return refundLines.any(
      (line) => line.remainingQuantity > 0,
    );
  }

  int get selectedItemCount {
    return refundLines.fold<int>(
      0,
      (sum, line) => sum + line.selectedQuantity,
    );
  }

  double get refundAmount {
    return refundLines.fold<double>(
      0,
      (sum, line) =>
          sum +
          (line.selectedQuantity * line.originalItem.price),
    );
  }

  // ======================================================
  // SELECT ORIGINAL BILL
  // ======================================================

  Future<void> selectBill(BillModel? bill) async {
    if (bill == null) return;

    final age = DateTime.now().difference(bill.createdAt);

    if (age.isNegative ||
        age > const Duration(hours: 24)) {
      setState(() {
        selectedBill = null;
        refundLines = [];
      });
      return;
    }

    final previousRefunds = allBills.where((refund) {
      return refund.transactionType == TransactionType.refund &&
          refund.originalBillNumber == bill.billNumber;
    }).toList();

    final lines = bill.items.map((originalItem) {
      int alreadyRefunded = 0;

      for (final refund in previousRefunds) {
        for (final refundItem in refund.items) {
          if (refundItem.menuItemId ==
              originalItem.menuItemId) {
            alreadyRefunded += refundItem.quantity.abs();
          }
        }
      }

      final remaining = (
        originalItem.quantity - alreadyRefunded
      ).clamp(0, originalItem.quantity).toInt();

      return _RefundLine(
        originalItem: originalItem,
        alreadyRefunded: alreadyRefunded,
        remainingQuantity: remaining,
      );
    }).toList();

    if (!mounted) return;

    setState(() {
      selectedBill = bill;
      refundLines = lines;
    });
  }

  // ======================================================
  // ITEM SELECTION
  // ======================================================

  void selectFullRefund() {
    setState(() {
      for (final line in refundLines) {
        line.selectedQuantity = line.remainingQuantity;
      }
    });
  }

  void clearSelection() {
    setState(() {
      for (final line in refundLines) {
        line.selectedQuantity = 0;
      }
    });
  }

  void toggleItem(_RefundLine line, bool selected) {
    setState(() {
      line.selectedQuantity =
          selected ? line.remainingQuantity : 0;
    });
  }

  void increaseQuantity(_RefundLine line) {
    if (line.selectedQuantity < line.remainingQuantity) {
      setState(() {
        line.selectedQuantity++;
      });
    }
  }

  void decreaseQuantity(_RefundLine line) {
    if (line.selectedQuantity > 0) {
      setState(() {
        line.selectedQuantity--;
      });
    }
  }

  // ======================================================
  // CONFIRM REFUND
  // ======================================================

  Future<void> confirmRefund() async {
    if (selectedBill == null || !isRefundEligible) return;

    if (selectedItemCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Please select at least one item to refund.',
          ),
        ),
      );
      return;
    }

    // Check the latest saved refund records before proceeding.
    final latestBills = await BillStorage.getBills();

    final latestRefunds = latestBills.where((refund) {
      return refund.transactionType == TransactionType.refund &&
          refund.originalBillNumber == selectedBill!.billNumber;
    }).toList();

    for (final line in refundLines) {
      int alreadyRefunded = 0;

      for (final refund in latestRefunds) {
        for (final item in refund.items) {
          if (item.menuItemId ==
              line.originalItem.menuItemId) {
            alreadyRefunded += item.quantity.abs();
          }
        }
      }

      final latestRemaining = (
        line.originalItem.quantity - alreadyRefunded
      ).clamp(0, line.originalItem.quantity).toInt();

      if (line.selectedQuantity > latestRemaining) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Some quantities have already been refunded. '
              'Please refresh and try again.',
            ),
          ),
        );

        await loadBills();
        return;
      }
    }

    if (!mounted) return;

    final age = DateTime.now().difference(
      selectedBill!.createdAt,
    );

    if (age.isNegative ||
        age > const Duration(hours: 24)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The refund eligibility period has expired.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Confirm Refund',
            style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Refund $selectedItemCount item(s) for '
            '₹${refundAmount.toStringAsFixed(2)}?\n\n'
            'This will create a separate refund record linked to '
            'bill ${selectedBill!.billNumber}.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Confirm Refund'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await saveRefund();
  }

  // ======================================================
  // SAVE REFUND AS A SEPARATE RECORD
  // ======================================================

  Future<void> saveRefund() async {
    if (selectedBill == null || isSaving) return;

    setState(() {
      isSaving = true;
    });

    try {
      final original = selectedBill!;

      final refundItems = refundLines
          .where((line) => line.selectedQuantity > 0)
          .map((line) {
        return BillItemModel(
          menuItemId: line.originalItem.menuItemId,
          name: line.originalItem.name,
          price: line.originalItem.price,
          quantity: -line.selectedQuantity,
          specialInstructions:
              line.originalItem.specialInstructions,
        );
      }).toList();

      final now = DateTime.now();

      final refundBill = BillModel(
        billNumber: 'REF${now.millisecondsSinceEpoch}',
        createdAt: now,
        orderType: original.orderType,
        items: refundItems,
        billingOutcome: 'Print Customer Refund Receipt',
        transactionType: TransactionType.refund,
        originalBillNumber: original.billNumber,
        branchId: original.branchId,
        branchName: original.branchName,
        createdBy: original.createdBy,
      );

      await BillStorage.saveBill(refundBill);

      if (!mounted) return;

      setState(() {
        allBills.add(refundBill);
        isSaving = false;
      });

      showRefundCompletion(refundBill);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save refund: $e'),
        ),
      );
    }
  }

  // ======================================================
  // REFUND COMPLETION
  // ======================================================

  void showRefundCompletion(BillModel refundBill) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Row(
            children: [
              Icon(
                Icons.check_circle_rounded,
                color: Colors.green,
                size: 27,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Refund Completed',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'The refund has been saved successfully on this device.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              _completionRow(
                'Refund Number',
                refundBill.billNumber,
              ),
              _completionRow(
                'Original Bill',
                refundBill.originalBillNumber ?? '-',
              ),
              _completionRow(
                'Refund Amount',
                '₹${refundBill.grandTotal.abs().toStringAsFixed(2)}',
              ),
              const SizedBox(height: 16),
              const Text(
                'Customer refund receipt',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 9),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    showRefundReceipt(refundBill);
                  },
                  icon: const Icon(Icons.receipt_long_rounded),
                  label: const Text('View Refund Receipt'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Done'),
            ),
          ],
        );
      },
    );
  }

  Widget _completionRow(String label, String value) {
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

  // ======================================================
  // CUSTOMER REFUND RECEIPT
  // ======================================================

  void showRefundReceipt(BillModel refund) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Customer Refund Receipt',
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
                  const Center(
                    child: Text('REFUND RECEIPT'),
                  ),
                  const Divider(height: 25),
                  Text('Refund: ${refund.billNumber}'),
                  Text(
                    'Original Bill: ${refund.originalBillNumber}',
                  ),
                  Text('Date: ${refund.createdAt.toLocal()}'),
                  const Divider(height: 25),
                  ...refund.items.map((item) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 5,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.name} × ${item.quantity.abs()}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Text(
                            '-₹${(item.price * item.quantity.abs()).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.red,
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
                          'Refund Total',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        '-₹${refund.grandTotal.abs().toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Center(
                    child: Text(
                      'Thank you.',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Refund receipt preview ready. '
                      'Physical printer connection is not configured yet.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.print_rounded),
              label: const Text('Print Receipt'),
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

  // ======================================================
  // MAIN SCREEN
  // ======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const SizedBox(height: 25),
                    _buildBillSelection(),
                    if (selectedBill != null) ...[
                      const SizedBox(height: 22),
                      _buildOriginalBillDetails(),
                      const SizedBox(height: 22),
                      if (isRefundEligible) ...[
                        _buildEligibilityCard(),
                        const SizedBox(height: 22),
                        _buildRefundItems(),
                        const SizedBox(height: 22),
                        _buildRefundSummary(),
                      ],
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  // ======================================================
  // HEADER
  // ======================================================

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Process Refund',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Select an original bill to start a refund.',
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
            Icons.assignment_return_rounded,
            color: AppColors.primary,
            size: 25,
          ),
        ),
      ],
    );
  }

  // ======================================================
  // BILL SELECTION
  // ======================================================

  Widget _buildBillSelection() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '1. Select Original Bill',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 14),
          if (salesBills.isEmpty)
            const Text(
              'No sale bills from the last 24 hours are available.',
              style: TextStyle(
                color: AppColors.textSecondary,
              ),
            )
          else
            DropdownButtonFormField<BillModel>(
              value: selectedBill,
              isExpanded: true,
              decoration: InputDecoration(
                hintText: 'Choose a bill',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: salesBills.map((bill) {
                return DropdownMenuItem<BillModel>(
                  value: bill,
                  child: Text(
                    '${bill.billNumber}  •  '
                    '₹${bill.grandTotal.toStringAsFixed(2)}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13),
                  ),
                );
              }).toList(),
              onChanged: selectBill,
            ),
        ],
      ),
    );
  }

  // ======================================================
  // ELIGIBILITY CARD
  // ======================================================

  Widget _buildEligibilityCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.green.shade200,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: Colors.green.shade700,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Refund Eligible',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'This sale is within the 24-hour refund period.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green.shade800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // ORIGINAL BILL DETAILS
  // ======================================================

  Widget _buildOriginalBillDetails() {
    final bill = selectedBill!;

    return _sectionCard(
      title: '2. Original Bill Details',
      child: Column(
        children: [
          _detailRow('Bill Number', bill.billNumber),
          _detailRow('Branch', bill.branchName),
          _detailRow(
            'Date',
            bill.createdAt.toLocal().toString().substring(0, 16),
          ),
          _detailRow(
            'Original Total',
            '₹${bill.grandTotal.toStringAsFixed(2)}',
          ),
        ],
      ),
    );
  }

  // ======================================================
  // REFUND ITEMS
  // ======================================================

  Widget _buildRefundItems() {
    return _sectionCard(
      title: '3. Select Items to Refund',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Choose individual items or refund all remaining quantities.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed:
                    hasRefundableItems ? selectFullRefund : null,
                child: const Text('Full Refund'),
              ),
              TextButton(
                onPressed: clearSelection,
                child: const Text('Clear Selection'),
              ),
            ],
          ),
          const Divider(height: 25),
          ...refundLines.map(_buildRefundItem),
        ],
      ),
    );
  }

  Widget _buildRefundItem(_RefundLine line) {
    final item = line.originalItem;
    final unavailable = line.remainingQuantity == 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: unavailable
            ? AppColors.background
            : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Checkbox(
                value: line.selectedQuantity > 0,
                onChanged: unavailable
                    ? null
                    : (value) {
                        toggleItem(line, value ?? false);
                      },
                activeColor: AppColors.primary,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${item.price.toStringAsFixed(2)} each',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '₹${(item.price * line.selectedQuantity).toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Original: ${item.quantity}  •  '
                    'Refunded: ${line.alreadyRefunded}  •  '
                    'Remaining: ${line.remainingQuantity}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: line.selectedQuantity > 0
                      ? () => decreaseQuantity(line)
                      : null,
                  icon: const Icon(
                    Icons.remove_circle_outline,
                  ),
                  color: AppColors.primary,
                  visualDensity: VisualDensity.compact,
                ),
                Text(
                  '${line.selectedQuantity}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                IconButton(
                  onPressed: !unavailable &&
                          line.selectedQuantity <
                              line.remainingQuantity
                      ? () => increaseQuantity(line)
                      : null,
                  icon: const Icon(
                    Icons.add_circle_outline,
                  ),
                  color: AppColors.primary,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          if (unavailable)
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.only(left: 42, top: 4),
                child: Text(
                  'Fully refunded',
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ======================================================
  // REFUND SUMMARY
  // ======================================================

  Widget _buildRefundSummary() {
    return _sectionCard(
      title: '4. Refund Summary',
      child: Column(
        children: [
          _detailRow(
            'Selected Items',
            '$selectedItemCount',
          ),
          _detailRow(
            'Refund Amount',
            '-₹${refundAmount.toStringAsFixed(2)}',
            valueColor: Colors.red.shade700,
          ),
          const Divider(height: 25),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: selectedItemCount == 0 || isSaving
                  ? null
                  : confirmRefund,
              icon: isSaving
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.check_circle_outline_rounded,
                    ),
              label: Text(
                isSaving ? 'Saving Refund...' : 'Confirm Refund',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // REUSABLE SECTION CARD
  // ======================================================

  Widget _sectionCard({
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  // ======================================================
  // DETAIL ROW
  // ======================================================

  Widget _detailRow(
    String label,
    String value, {
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// REFUND LINE MODEL
// ======================================================

class _RefundLine {
  final BillItemModel originalItem;
  final int alreadyRefunded;
  final int remainingQuantity;

  int selectedQuantity = 0;

  _RefundLine({
    required this.originalItem,
    required this.alreadyRefunded,
    required this.remainingQuantity,
  });
}
