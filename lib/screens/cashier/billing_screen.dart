
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../models/bill_model.dart';
import '../../models/branch_model.dart';
import '../../services/branch_store.dart';
import '../../services/audit_log_store.dart';
import 'refund_screen.dart';
import '../../models/menu_item_model.dart';
import '../../services/menu_store.dart';

// ======================================================
// 1. MENU PRODUCT MODEL
// ======================================================

class MenuProduct {
  final String id;
  final String name;
  final String category;
  final double price;

  const MenuProduct({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
  });
}

// ======================================================
// 2. CART ITEM MODEL
// ======================================================

class CartLine {
  final MenuProduct product;
  int quantity;
  String specialInstructions;

  CartLine({
    required this.product,
    this.quantity = 1,
    this.specialInstructions = '',
  });

  double get total => product.price * quantity;
}

// ======================================================
// 3. BILLING / MENU SELECTION SCREEN
// ======================================================

class BillingScreen extends StatefulWidget {
  final bool isSuperAdmin;
  final String? assignedBranchId;
  final String loggedInUsername;

  const BillingScreen({
    super.key,
    this.isSuperAdmin = false,
    this.assignedBranchId,
    this.loggedInUsername = 'Cashier',
  });

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  final TextEditingController searchController =
      TextEditingController();

  String selectedCategory = 'All';
  String searchText = '';
  String? selectedBranchId;

  final List<CartLine> cart = [];

  List<MenuProduct> get menuItems {
    return MenuStore.instance.items.value
        .where((item) => !item.isArchived && item.isAvailable)
        .map(
          (item) => MenuProduct(
            id: item.id,
            name: item.name,
            category: item.category,
            price: item.price,
          ),
        )
        .toList();
  }

  final List<String> categories = const [
    'All',
    'Main Course',
    'Rice',
    'Breads',
    'Snacks',
    'Drinks',
    'Desserts',
  ];

  BranchModel get fallbackBranch => BranchModel(
        id: widget.assignedBranchId ?? 'unassigned_branch',
        name: 'Assigned Branch Unavailable',
        address: 'Mumbai',
        phone: '9876543210',
        color: const Color(0xFF263A35),
      );

  bool hasValidAssignedBranch(List<BranchModel> branches) {
    if (widget.isSuperAdmin) {
      return branches.isNotEmpty;
    }

    if (widget.assignedBranchId == null ||
        widget.assignedBranchId!.isEmpty) {
      return false;
    }

    return branches.any(
      (branch) => branch.id == widget.assignedBranchId,
    );
  }

  BranchModel get selectedBranch {
    final branches = BranchStore.branches.value;

    if (branches.isEmpty) {
      return fallbackBranch;
    }

    if (widget.isSuperAdmin) {
      if (selectedBranchId != null) {
        for (final branch in branches) {
          if (branch.id == selectedBranchId) {
            return branch;
          }
        }
      }

      return branches.first;
    }

    for (final branch in branches) {
      if (branch.id == widget.assignedBranchId) {
        return branch;
      }
    }

    return fallbackBranch;
  }

  List<MenuProduct> get filteredItems {
    return menuItems.where((item) {
      final matchesCategory = selectedCategory == 'All' ||
          item.category == selectedCategory;

      final matchesSearch = item.name
          .toLowerCase()
          .contains(searchText.toLowerCase());

      return matchesCategory && matchesSearch;
    }).toList();
  }

  int get totalQuantity =>
      cart.fold(0, (sum, item) => sum + item.quantity);

  double get grandTotal =>
      cart.fold(0, (sum, item) => sum + item.total);

  void addToCart(MenuProduct product) {
    setState(() {
      final index = cart.indexWhere(
        (line) => line.product.id == product.id,
      );

      if (index >= 0) {
        cart[index].quantity++;
      } else {
        cart.add(CartLine(product: product));
      }
    });
  }

  void continueToReview() {
    if (cart.isEmpty) return;

    final branch = selectedBranch;

    if (!widget.isSuperAdmin &&
        branch.id != widget.assignedBranchId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Your assigned branch is unavailable. Please contact your administrator.',
          ),
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(
          name: '/billing-order-review',
        ),
        builder: (_) => OrderReviewPreviewScreen(
          items: cart,
          branch: branch,
          isSuperAdmin: widget.isSuperAdmin,
          createdBy: widget.isSuperAdmin
              ? 'Super Admin'
              : widget.loggedInUsername,
        ),
      ),
    ).then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void openRefundScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const RefundScreen(
          isSuperAdmin: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<MenuItemModel>>(
      valueListenable: MenuStore.instance.items,
      builder: (context, menuData, _) {
        return ValueListenableBuilder<List<BranchModel>>(
          valueListenable: BranchStore.branches,
          builder: (context, branches, _) {
            if (widget.isSuperAdmin &&
                branches.isNotEmpty &&
                !branches.any((b) => b.id == selectedBranchId)) {
              selectedBranchId = branches.first.id;
            }

            final branch = selectedBranch;
            final branchAvailable =
                hasValidAssignedBranch(branches);

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              'New Bill',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'Select items to create a new order.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.isSuperAdmin) ...[
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: openRefundScreen,
                          icon: const Icon(Icons.currency_exchange),
                          label: const Text('Process Refund'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            side: const BorderSide(
                              color: AppColors.primary,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),

                  if (widget.isSuperAdmin) ...[
                    const SizedBox(height: 18),
                    const Text(
                      'Select Branch',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: branches.isEmpty
                          ? null
                          : branches.any(
                                  (b) => b.id == selectedBranchId)
                              ? selectedBranchId
                              : branches.first.id,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.store_outlined,
                          color: AppColors.primary,
                        ),
                        filled: true,
                        fillColor: AppColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                      ),
                      hint: const Text('Select a branch'),
                      items: branches.map((branch) {
                        return DropdownMenuItem<String>(
                          value: branch.id,
                          child: Text(branch.name),
                        );
                      }).toList(),
                      onChanged: branches.isEmpty
                          ? null
                          : (value) {
                              if (value == null) return;
                              setState(() {
                                selectedBranchId = value;
                              });
                            },
                    ),
                    if (branches.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'No branches available.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],

                  if (!widget.isSuperAdmin) ...[
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.highlight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.store_outlined,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              branchAvailable
                                  ? 'Billing Branch: ${branch.name}'
                                  : 'Assigned branch unavailable. Please contact your administrator.',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  TextField(
                    controller: searchController,
                    onChanged: (value) {
                      setState(() => searchText = value);
                    },
                    decoration: InputDecoration(
                      hintText: 'Search menu items...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchText.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                searchController.clear();
                                setState(() => searchText = '');
                              },
                              icon: const Icon(Icons.close),
                            )
                          : null,
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.border,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(
                          color: AppColors.border,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: categories.map((category) {
                        final selected =
                            selectedCategory == category;

                        return Padding(
                          padding:
                              const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.surface,
                            labelStyle: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                            onSelected: (_) {
                              setState(() {
                                selectedCategory = category;
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Available Menu',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '${filteredItems.length} items',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  Expanded(
                    child: filteredItems.isEmpty
                        ? const Center(
                            child: Text(
                              'No menu items found.',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          )
                        : GridView.builder(
                            itemCount: filteredItems.length,
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 230,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              mainAxisExtent: 112,
                            ),
                            itemBuilder: (context, index) {
                              final item = filteredItems[index];

                              final cartIndex = cart.indexWhere(
                                (line) =>
                                    line.product.id == item.id,
                              );

                              final quantity = cartIndex >= 0
                                  ? cart[cartIndex].quantity
                                  : 0;

                              return InkWell(
                                borderRadius:
                                    BorderRadius.circular(13),
                                onTap: () => addToCart(item),
                                child: Container(
                                  padding:
                                      const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius:
                                        BorderRadius.circular(13),
                                    border: Border.all(
                                      color: quantity > 0
                                          ? AppColors.primary
                                          : AppColors.border,
                                      width:
                                          quantity > 0 ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.name,
                                              maxLines: 2,
                                              overflow:
                                                  TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight:
                                                    FontWeight.w600,
                                                color: AppColors
                                                    .textPrimary,
                                              ),
                                            ),
                                          ),
                                          if (quantity > 0)
                                            Container(
                                              padding:
                                                  const EdgeInsets
                                                      .symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color:
                                                    AppColors.highlight,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        20),
                                              ),
                                              child: Text(
                                                '$quantity',
                                                style: const TextStyle(
                                                  fontWeight:
                                                      FontWeight.bold,
                                                  color:
                                                      AppColors.primary,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment
                                                .spaceBetween,
                                        children: [
                                          Text(
                                            '₹${item.price.toStringAsFixed(0)}',
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontWeight:
                                                  FontWeight.bold,
                                              fontSize: 16,
                                            ),
                                          ),
                                          const Icon(
                                            Icons.add_circle,
                                            color: AppColors.primary,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$totalQuantity items selected',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '₹${grandTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: cart.isEmpty ||
                                  !branchAvailable
                              ? null
                              : continueToReview,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                AppColors.highlight,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 15,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.arrow_forward),
                          label: const Text('Next'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

// ======================================================
// 4. ORDER REVIEW SCREEN
// ======================================================

class OrderReviewPreviewScreen extends StatefulWidget {
  final List<CartLine> items;
  final BranchModel branch;
  final bool isSuperAdmin;
  final String createdBy;

  const OrderReviewPreviewScreen({
    super.key,
    required this.items,
    required this.branch,
    required this.isSuperAdmin,
    required this.createdBy,
  });

  @override
  State<OrderReviewPreviewScreen> createState() =>
      _OrderReviewPreviewScreenState();
}

class _OrderReviewPreviewScreenState
    extends State<OrderReviewPreviewScreen> {
  String selectedOrderType = 'Dine In';

  double get total =>
      widget.items.fold(0, (sum, item) => sum + item.total);

  int get totalQuantity =>
      widget.items.fold(0, (sum, item) => sum + item.quantity);

  void changeQuantity(CartLine item, int change) {
    setState(() {
      item.quantity += change;
      if (item.quantity <= 0) {
        widget.items.remove(item);
      }
    });
  }

  void continueToBillingOutcome() {
    if (widget.items.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        settings: const RouteSettings(name: '/billing-outcome'),
        builder: (_) => BillingOutcomeScreen(
          items: widget.items,
          orderType: selectedOrderType,
          branch: widget.branch,
          isSuperAdmin: widget.isSuperAdmin,
          createdBy: widget.createdBy,
        ),
      ),
    );
  }

  Widget buildOrderTypeOption(String type, IconData icon) {
    final isSelected = selectedOrderType == type;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => selectedOrderType = type),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.highlight
                : AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                color: isSelected
                    ? AppColors.primary
                    : AppColors.textSecondary,
                size: 23,
              ),
              const SizedBox(height: 7),
              Text(
                type,
                style: TextStyle(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (isSelected) ...[
                const SizedBox(height: 5),
                const Icon(
                  Icons.check_circle,
                  color: AppColors.primary,
                  size: 16,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Order Review'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.highlight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.store_outlined,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Billing Branch',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          widget.branch.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Order Type',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      buildOrderTypeOption(
                        'Dine In',
                        Icons.restaurant,
                      ),
                      const SizedBox(width: 12),
                      buildOrderTypeOption(
                        'Takeaway',
                        Icons.takeout_dining,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Selected Items',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  '$totalQuantity items',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: widget.items.isEmpty
                    ? const Center(
                        child: Text('No items in this order.'),
                      )
                    : ListView.separated(
                        itemCount: widget.items.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 24),
                        itemBuilder: (context, index) {
                          final item = widget.items[index];

                          return Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.product.name,
                                          style: const TextStyle(
                                            fontWeight:
                                                FontWeight.w600,
                                            fontSize: 15,
                                            color: AppColors
                                                .textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          '₹${item.product.price.toStringAsFixed(2)} each',
                                          style: const TextStyle(
                                            color: AppColors
                                                .textSecondary,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.highlight,
                                      borderRadius:
                                          BorderRadius.circular(9),
                                    ),
                                    child: Row(
                                      mainAxisSize:
                                          MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          visualDensity:
                                              VisualDensity.compact,
                                          constraints:
                                              const BoxConstraints(
                                            minWidth: 34,
                                            minHeight: 36,
                                          ),
                                          onPressed: () =>
                                              changeQuantity(item, -1),
                                          icon: const Icon(
                                            Icons.remove,
                                            size: 17,
                                          ),
                                          color: AppColors.primary,
                                        ),
                                        Text(
                                          '${item.quantity}',
                                          style: const TextStyle(
                                            fontWeight:
                                                FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        IconButton(
                                          visualDensity:
                                              VisualDensity.compact,
                                          constraints:
                                              const BoxConstraints(
                                            minWidth: 34,
                                            minHeight: 36,
                                          ),
                                          onPressed: () =>
                                              changeQuantity(item, 1),
                                          icon: const Icon(
                                            Icons.add,
                                            size: 17,
                                          ),
                                          color: AppColors.primary,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  SizedBox(
                                    width: 75,
                                    child: Text(
                                      '₹${item.total.toStringAsFixed(2)}',
                                      textAlign: TextAlign.end,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                key: ValueKey(
                                  '${item.product.name}_${widget.items.length}',
                                ),
                                initialValue:
                                    item.specialInstructions,
                                onChanged: (value) {
                                  item.specialInstructions = value;
                                },
                                decoration: InputDecoration(
                                  hintText:
                                      'Special instructions (optional)',
                                  hintStyle:
                                      const TextStyle(fontSize: 12),
                                  isDense: true,
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 11,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.edit_note,
                                    size: 19,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(9),
                                  ),
                                ),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ),

            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Grand Total',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '₹${total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: widget.items.isEmpty
                    ? null
                    : continueToBillingOutcome,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Next'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.add),
                label: const Text('Add More Items'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(
                    color: AppColors.primary,
                  ),
                  padding:
                      const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// 5. BILLING OUTCOME SCREEN
// ======================================================

class BillingOutcomeScreen extends StatefulWidget {
  final List<CartLine> items;
  final String orderType;
  final BranchModel branch;
  final bool isSuperAdmin;
  final String createdBy;

  const BillingOutcomeScreen({
    super.key,
    required this.items,
    required this.orderType,
    required this.branch,
    required this.isSuperAdmin,
    required this.createdBy,
  });

  @override
  State<BillingOutcomeScreen> createState() =>
      _BillingOutcomeScreenState();
}

class _BillingOutcomeScreenState
    extends State<BillingOutcomeScreen> {
  late final DateTime billDate;
  late final String billNumber;

  bool processing = false;

  double get grandTotal =>
      widget.items.fold(0, (sum, item) => sum + item.total);

  @override
  void initState() {
    super.initState();
    billDate = DateTime.now();
    billNumber = 'POS${billDate.millisecondsSinceEpoch}';
  }

  String get formattedDate {
    final day = billDate.day.toString().padLeft(2, '0');
    final month = billDate.month.toString().padLeft(2, '0');
    final year = billDate.year;
    final hour = billDate.hour.toString().padLeft(2, '0');
    final minute = billDate.minute.toString().padLeft(2, '0');

    return '$day/$month/$year  $hour:$minute';
  }

  Future<void> completeBilling(String outcome) async {
    if (processing || widget.items.isEmpty) return;

    setState(() => processing = true);

    try {
      final bill = BillModel(
        billNumber: billNumber,
        createdAt: billDate,
        branchId: widget.branch.id,
        branchName: widget.branch.name,
        createdBy: widget.createdBy,
        orderType: widget.orderType == 'Dine In'
            ? OrderType.dineIn
            : OrderType.takeaway,
        items: widget.items.map((item) {
          return BillItemModel(
            menuItemId: item.product.id,
            name: item.product.name,
            price: item.product.price,
            quantity: item.quantity,
            specialInstructions: item.specialInstructions,
          );
        }).toList(),
        billingOutcome: outcome,
      );

      await BillStorage.saveBill(bill);

      // ==================================================
      // AUDIT LOG: BILL CREATED
      // This runs only after the bill has been saved.
      // ==================================================

      AuditLogStore.record(
        action: 'Bill Created',
        entity: 'Bill',
        entityId: bill.billNumber,
        oldValue: 'N/A',
        newValue:
            'Amount: ₹${grandTotal.toStringAsFixed(2)}\n '
            'Branch: ${widget.branch.name}\n '
            'Branch ID: ${widget.branch.id}\n '
            'Created By: ${widget.createdBy}\n '
            'Order Type: ${widget.orderType}\n'
            'Billing Outcome: $outcome\n '
            'Items: ${widget.items.length}',
      );

      if (!mounted) return;

      String printStatus;

      if (outcome == 'Save Only') {
        printStatus = 'Not requested';
      } else if (outcome == 'Print Kitchen Slip') {
        printStatus = 'Kitchen slip print simulated';
      } else {
        printStatus =
            'Kitchen slip and customer bill print simulated';
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          settings: const RouteSettings(
            name: '/billing-completion',
          ),
          builder: (_) => BillingCompletionScreen(
            items: widget.items,
            orderType: widget.orderType,
            branch: widget.branch,
            billNumber: billNumber,
            billDate: billDate,
            formattedDate: formattedDate,
            outcome: outcome,
            printStatus: printStatus,
          ),
        ),
      ).then((_) {
        if (mounted) {
          setState(() => processing = false);
        }
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => processing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save bill: $error'),
        ),
      );
    }
  }

  Widget buildOutcomeOption({
    required String title,
    required String description,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: processing ? null : onPressed,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Billing Outcome'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'How would you like to complete this bill?',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Choose one of the following options.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 22),

          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: AppColors.highlight,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'CURRENT ORDER',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  billNumber,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.branch.name,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${widget.items.length} different items · ${widget.orderType}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Grand Total',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '₹${grandTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          buildOutcomeOption(
            title: 'Save Only',
            description:
                'Save the bill without printing any documents.',
            onPressed: () => completeBilling('Save Only'),
          ),

          const SizedBox(height: 14),

          buildOutcomeOption(
            title: 'Print Kitchen Slip',
            description:
                'Save the bill and print the kitchen order slip only.',
            onPressed: () =>
                completeBilling('Print Kitchen Slip'),
          ),

          const SizedBox(height: 14),

          buildOutcomeOption(
            title: 'Print Kitchen Slip and Customer Bill',
            description:
                'Save the bill and print both the kitchen slip and customer bill.',
            onPressed: () => completeBilling(
              'Print Kitchen Slip and Customer Bill',
            ),
          ),

          if (processing) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ],

          const SizedBox(height: 20),

          const Text(
            'Note: Saving, printing and synchronization are '
            'demonstration statuses until the actual device '
            'storage and printer integrations are connected.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// 6. BILLING COMPLETION SCREEN
// ======================================================

class BillingCompletionScreen extends StatelessWidget {
  final List<CartLine> items;
  final String orderType;
  final BranchModel branch;
  final String billNumber;
  final DateTime billDate;
  final String formattedDate;
  final String outcome;
  final String printStatus;

  const BillingCompletionScreen({
    super.key,
    required this.items,
    required this.orderType,
    required this.branch,
    required this.billNumber,
    required this.billDate,
    required this.formattedDate,
    required this.outcome,
    required this.printStatus,
  });

  double get grandTotal =>
      items.fold(0, (sum, item) => sum + item.total);

  String get customerBillText {
    final buffer = StringBuffer();

    buffer.writeln('RESTAURANT NAME');
    buffer.writeln(branch.name);
    buffer.writeln(branch.address);
    buffer.writeln('Phone: ${branch.phone}');
    buffer.writeln();
    buffer.writeln('CUSTOMER BILL');
    buffer.writeln('--------------------------------');
    buffer.writeln('Bill No: $billNumber');
    buffer.writeln('Date: $formattedDate');
    buffer.writeln('Order Type: $orderType');
    buffer.writeln('--------------------------------');
    buffer.writeln('ITEM          QTY    PRICE    TOTAL');

    for (final item in items) {
      buffer.writeln(item.product.name);
      buffer.writeln(
        '${item.quantity} x '
        '₹${item.product.price.toStringAsFixed(2)}'
        ' = ₹${item.total.toStringAsFixed(2)}',
      );
    }

    buffer.writeln('--------------------------------');
    buffer.writeln(
      'Grand Total: ₹${grandTotal.toStringAsFixed(2)}',
    );
    buffer.writeln('--------------------------------');
    buffer.writeln();
    buffer.writeln('Thank you! Visit again.');

    return buffer.toString();
  }

  String get kitchenSlipText {
    final buffer = StringBuffer();

    buffer.writeln('RESTAURANT NAME');
    buffer.writeln(branch.name);
    buffer.writeln(branch.address);
    buffer.writeln('Phone: ${branch.phone}');
    buffer.writeln('KITCHEN ORDER SLIP');
    buffer.writeln('--------------------------------');
    buffer.writeln('Bill No: $billNumber');
    buffer.writeln('Date: $formattedDate');
    buffer.writeln('Order Type: $orderType');
    buffer.writeln('--------------------------------');

    for (final item in items) {
      buffer.writeln(
        '${item.product.name}  x${item.quantity}',
      );

      if (item.specialInstructions.trim().isNotEmpty) {
        buffer.writeln(
          'Note: ${item.specialInstructions.trim()}',
        );
      }

      buffer.writeln();
    }

    buffer.writeln('--------------------------------');
    buffer.writeln(
      'Total Items: ${items.fold(0, (sum, item) => sum + item.quantity)}',
    );
    buffer.writeln(
      'Total: ₹${grandTotal.toStringAsFixed(2)}',
    );
    buffer.writeln('--------------------------------');

    return buffer.toString();
  }

  void showPrintPreview(
    BuildContext context,
    String title,
    String content,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Text(title),
          content: SingleChildScrollView(
            child: SelectableText(
              content,
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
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

  Widget buildStatusRow({
    required IconData icon,
    required String title,
    required String status,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Flexible(
            child: Text(
              status,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void startNewBill(BuildContext context) {
    items.clear();

    Navigator.popUntil(
      context,
      (route) =>
          route.settings.name == '/billing-order-review',
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final kitchenSlipSelected =
        outcome == 'Print Kitchen Slip' ||
        outcome == 'Print Kitchen Slip and Customer Bill';

    final customerBillSelected =
        outcome == 'Print Kitchen Slip and Customer Bill';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Billing Completed'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primary,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.highlight,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Container(
                          height: 64,
                          width: 64,
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_circle,
                            size: 42,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Bill Completed',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'The billing workflow has been completed.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'BILL DETAILS',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        buildStatusRow(
                          icon: Icons.receipt_long,
                          title: 'Bill Number',
                          status: billNumber,
                        ),
                        buildStatusRow(
                          icon: Icons.store_outlined,
                          title: 'Branch',
                          status: branch.name,
                        ),
                        buildStatusRow(
                          icon: Icons.calendar_today,
                          title: 'Date & Time',
                          status: formattedDate,
                        ),
                        buildStatusRow(
                          icon: Icons.restaurant,
                          title: 'Order Type',
                          status: orderType,
                        ),
                        const Divider(height: 24),
                        Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Grand Total',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '₹${grandTotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'BILLING STATUS',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        buildStatusRow(
                          icon: Icons.save_outlined,
                          title: 'Bill Save',
                          status: 'Saved on this device',
                        ),
                        buildStatusRow(
                          icon: Icons.print_outlined,
                          title: 'Printing',
                          status: printStatus,
                        ),
                        buildStatusRow(
                          icon: Icons.sync,
                          title: 'Synchronization',
                          status: 'Pending',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  if (kitchenSlipSelected ||
                      customerBillSelected) ...[
                    const Text(
                      'Document Previews',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  if (kitchenSlipSelected)
                    OutlinedButton.icon(
                      onPressed: () {
                        showPrintPreview(
                          context,
                          'Kitchen Slip Preview',
                          kitchenSlipText,
                        );
                      },
                      icon: const Icon(Icons.restaurant),
                      label: const Text('View Kitchen Slip'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.primary,
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),

                  if (customerBillSelected) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        showPrintPreview(
                          context,
                          'Customer Bill Preview',
                          customerBillText,
                        );
                      },
                      icon: const Icon(Icons.receipt_long),
                      label: const Text('View Customer Bill'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.primary,
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  const Text(
                    'Demo note: The local save, printer and server '
                    'synchronization statuses are placeholders. '
                    'Actual storage, printing and synchronization '
                    'will be connected during integration.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(
                  top: BorderSide(color: AppColors.border),
                ),
              ),
              child: ElevatedButton.icon(
                onPressed: () => startNewBill(context),
                icon: const Icon(Icons.add),
                label: const Text('New Bill'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
