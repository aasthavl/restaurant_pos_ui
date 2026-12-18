
import 'package:flutter/material.dart';

import '../../models/menu_item_model.dart';
import '../../services/menu_store.dart';

class MenuManagementScreen extends StatefulWidget {
  const MenuManagementScreen({super.key});

  @override
  State<MenuManagementScreen> createState() =>
      _MenuManagementScreenState();
}

class _MenuManagementScreenState extends State<MenuManagementScreen>
    with SingleTickerProviderStateMixin {
  static const Color primaryGreen = Color(0xFF263A35);
  static const Color terracotta = Color(0xFFD58B60);
  static const Color pageBackground = Color(0xFFFAFAF7);
  static const Color paleSage = Color(0xFFE9EDE9);

  final MenuStore store = MenuStore.instance;
  final TextEditingController searchController = TextEditingController();

  late TabController tabController;

  String selectedCategory = 'All';
  String searchText = '';

  bool isOpeningAddDialog = false;

  final List<String> categories = [
    'All',
    'Main Course',
    'Rice',
    'Breads',
    'Snacks',
    'Drinks',
    'Desserts',
  ];

  @override
  void initState() {
    super.initState();

    tabController = TabController(length: 3, vsync: this);
    tabController.addListener(_handleTabChange);
  }

  void _handleTabChange() {
    if (!mounted) return;

    setState(() {});

    // Add Menu is an action tab that opens the existing item form.
    if (tabController.index == 1 && !isOpeningAddDialog) {
      isOpeningAddDialog = true;

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;

        await showItemDialog();

        if (!mounted) return;

        isOpeningAddDialog = false;
        tabController.animateTo(0);
      });
    }
  }

  @override
  void dispose() {
    tabController.removeListener(_handleTabChange);
    tabController.dispose();
    searchController.dispose();
    super.dispose();
  }

  List<MenuItemModel> getFilteredItems(
    List<MenuItemModel> allItems,
  ) {
    final bool archivedTab = tabController.index == 2;

    return allItems.where((item) {
      final matchesTab = item.isArchived == archivedTab;

      final matchesCategory = selectedCategory == 'All' ||
          item.category == selectedCategory;

      final query = searchText.toLowerCase();

      final matchesSearch =
          item.name.toLowerCase().contains(query) ||
          item.id.toLowerCase().contains(query) ||
          item.itemCode.toLowerCase().contains(query);

      return matchesTab && matchesCategory && matchesSearch;
    }).toList();
  }

  void showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> showItemDialog({
    MenuItemModel? existingItem,
  }) async {
    final isEditing = existingItem != null;

    final result = await showDialog<MenuItemModel>(
      context: context,
      builder: (_) => _MenuItemDialog(
        existingItem: existingItem,
        store: store,
      ),
    );

    if (!mounted || result == null) return;

    try {
      if (isEditing) {
        store.updateItem(result);
      } else {
        store.addItem(result);
      }

      showMessage(
        isEditing
            ? 'Menu item updated successfully.'
            : 'Menu item added successfully.',
      );
    } catch (e) {
      showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> showPriceDialog(MenuItemModel item) async {
    final price = await showDialog<double>(
      context: context,
      builder: (_) => _PriceDialog(
        initialPrice: item.price,
      ),
    );

    if (!mounted || price == null) return;

    try {
      store.updatePrice(item.id, price);
      showMessage('Price updated successfully.');
    } catch (e) {
      showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> confirmArchive(MenuItemModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Archive Menu Item?'),
        content: Text(
          'Are you sure you want to archive "${item.name}"? '
          'It will no longer appear in the active menu.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: terracotta,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );

    if (!mounted || confirm != true) return;

    store.archiveItem(item.id);
    showMessage('${item.name} has been archived.');
  }

  Future<void> confirmRestore(MenuItemModel item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore Menu Item?'),
        content: Text(
          'Restore "${item.name}" to the active menu?',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryGreen,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (!mounted || confirm != true) return;

    store.restoreItem(item.id);
    showMessage('${item.name} has been restored.');
  }

  Widget _buildSummaryCards(List<MenuItemModel> items) {
    final active =
        items.where((item) => !item.isArchived).length;

    final archived =
        items.where((item) => item.isArchived).length;

    final unavailable = items
        .where(
          (item) => !item.isArchived && !item.isAvailable,
        )
        .length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 650;

        final cards = [
          _summaryCard(
            'Active Items',
            active.toString(),
            Icons.restaurant_menu,
            primaryGreen,
          ),
          _summaryCard(
            'Archived Items',
            archived.toString(),
            Icons.archive_outlined,
            terracotta,
          ),
          _summaryCard(
            'Unavailable',
            unavailable.toString(),
            Icons.visibility_off_outlined,
            Colors.blueGrey,
          ),
        ];

        if (compact) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 10),
                  Expanded(child: cards[1]),
                ],
              ),
              const SizedBox(height: 10),
              cards[2],
            ],
          );
        }

        return Row(
          children: [
            for (int i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i != cards.length - 1)
                const SizedBox(width: 14),
            ],
          ],
        );
      },
    );
  }

  Widget _summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              icon,
              color: color,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: primaryGreen,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemCard(MenuItemModel item) {
    final archived = item.isArchived;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: paleSage,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.restaurant,
                  color: primaryGreen,
                ),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                tooltip: 'Item actions',
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      showItemDialog(existingItem: item);
                      break;
                    case 'price':
                      showPriceDialog(item);
                      break;
                    case 'archive':
                      confirmArchive(item);
                      break;
                    case 'restore':
                      confirmRestore(item);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  if (!archived) ...[
                    const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.edit_outlined),
                        title: Text('Edit Item'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'price',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.currency_rupee),
                        title: Text('Edit Price'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'archive',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.archive_outlined),
                        title: Text('Archive Item'),
                      ),
                    ),
                  ] else
                    const PopupMenuItem(
                      value: 'restore',
                      child: ListTile(
                        dense: true,
                        leading: Icon(Icons.unarchive_outlined),
                        title: Text('Restore Item'),
                      ),
                    ),
                ],
                child: const Icon(
                  Icons.more_vert,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            item.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: primaryGreen,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            item.category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 13),
          Text(
            '₹${item.price.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: terracotta,
            ),
          ),
          const SizedBox(height: 12),
          _detailLine('Item ID', item.id),
          const SizedBox(height: 5),
          _detailLine('Item Code', item.itemCode),
          const SizedBox(height: 12),
          Row(
            children: [
              Flexible(
                child: _statusChip(
                  archived
                      ? 'Archived'
                      : item.isAvailable
                          ? 'Available'
                          : 'Unavailable',
                  archived
                      ? Colors.blueGrey
                      : item.isAvailable
                          ? Colors.green
                          : terracotta,
                ),
              ),
              const Spacer(),
              if (!archived)
                SizedBox(
                  height: 30,
                  child: Transform.scale(
                    scale: 0.8,
                    child: Switch(
                      value: item.isAvailable,
                      activeThumbColor: primaryGreen,
                      onChanged: (value) {
                        store.setAvailability(item.id, value);

                        showMessage(
                          value
                              ? '${item.name} is now available.'
                              : '${item.name} is now unavailable.',
                        );
                      },
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailLine(String label, String value) {
    return Row(
      children: [
        SizedBox(
          width: 65,
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.black45,
              fontSize: 11,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: primaryGreen,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool archived) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              archived
                  ? Icons.archive_outlined
                  : Icons.restaurant_menu,
              size: 54,
              color: Colors.black26,
            ),
            const SizedBox(height: 12),
            Text(
              archived
                  ? 'No archived items'
                  : 'No menu items found',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: primaryGreen,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              archived
                  ? 'Items you archive will appear here.'
                  : 'Try changing your search or add a new menu item.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: pageBackground,
        elevation: 0,
        foregroundColor: primaryGreen,
        title: const Text(
          'Menu Management',
          style: TextStyle(
            color: primaryGreen,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: TabBar(
          controller: tabController,
          labelColor: primaryGreen,
          unselectedLabelColor: Colors.black54,
          indicatorColor: terracotta,
          tabs: const [
            Tab(text: 'Active Menu'),
            Tab(
              icon: Icon(Icons.add_circle_outline),
              text: 'Add Menu',
            ),
            Tab(text: 'Archived'),
          ],
        ),
      ),
      body: ValueListenableBuilder<List<MenuItemModel>>(
        valueListenable: store.items,
        builder: (context, allItems, _) {
          final filteredItems = getFilteredItems(allItems);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  18,
                  18,
                  18,
                  10,
                ),
                child: Column(
                  children: [
                    _buildSummaryCards(allItems),
                    const SizedBox(height: 18),
                    TextField(
                      controller: searchController,
                      onChanged: (value) {
                        setState(() => searchText = value);
                      },
                      decoration: InputDecoration(
                        hintText:
                            'Search by item name, ID or code...',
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
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 39,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          final selected =
                              selectedCategory == category;

                          return ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            selectedColor: paleSage,
                            backgroundColor: Colors.white,
                            labelStyle: TextStyle(
                              color: selected
                                  ? primaryGreen
                                  : Colors.black54,
                              fontWeight: selected
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                            onSelected: (_) {
                              setState(() {
                                selectedCategory = category;
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filteredItems.isEmpty
                    ? _buildEmptyState(
                        tabController.index == 2,
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          int columns = 1;

                          if (constraints.maxWidth >= 1050) {
                            columns = 3;
                          } else if (constraints.maxWidth >= 650) {
                            columns = 2;
                          }

                          return GridView.builder(
                            padding: const EdgeInsets.fromLTRB(
                              18,
                              8,
                              18,
                              18,
                            ),
                            itemCount: filteredItems.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              mainAxisExtent: 290,
                            ),
                            itemBuilder: (context, index) {
                              return _buildItemCard(
                                filteredItems[index],
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ======================================================
// ADD / EDIT MENU ITEM DIALOG
// ======================================================

class _MenuItemDialog extends StatefulWidget {
  final MenuItemModel? existingItem;
  final MenuStore store;

  const _MenuItemDialog({
    required this.existingItem,
    required this.store,
  });

  @override
  State<_MenuItemDialog> createState() =>
      _MenuItemDialogState();
}

class _MenuItemDialogState extends State<_MenuItemDialog> {
  static const Color primaryGreen = Color(0xFF263A35);
  static const Color pageBackground = Color(0xFFFAFAF7);

  late final TextEditingController idController;
  late final TextEditingController codeController;
  late final TextEditingController nameController;
  late final TextEditingController priceController;

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  late String category;
  late bool available;

  final List<String> categories = [
    'Main Course',
    'Rice',
    'Breads',
    'Snacks',
    'Drinks',
    'Desserts',
  ];

  bool get isEditing => widget.existingItem != null;

  @override
  void initState() {
    super.initState();

    final item = widget.existingItem;

    idController = TextEditingController(
      text: item?.id ?? '',
    );
    codeController = TextEditingController(
      text: item?.itemCode ?? '',
    );
    nameController = TextEditingController(
      text: item?.name ?? '',
    );
    priceController = TextEditingController(
      text: item == null ? '' : item.price.toString(),
    );

    category = item?.category ?? 'Main Course';

    if (!categories.contains(category)) {
      category = 'Main Course';
    }

    available = item?.isAvailable ?? true;
  }

  @override
  void dispose() {
    idController.dispose();
    codeController.dispose();
    nameController.dispose();
    priceController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: pageBackground,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: primaryGreen,
        ),
      ),
    );
  }

  Widget _formField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool enabled = true,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: keyboardType,
      decoration: _inputDecoration(label).copyWith(
        hintText: hint,
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return 'This field is required.';
        }

        if (label == 'Price (₹)') {
          final price = double.tryParse(value.trim());

          if (price == null || price <= 0) {
            return 'Enter a valid price.';
          }
        }

        return null;
      },
    );
  }

  void _save() {
    if (!formKey.currentState!.validate()) return;

    final id = idController.text.trim();
    final code = codeController.text.trim();
    final existingItem = widget.existingItem;

    if (widget.store.isIdTaken(
      id,
      exceptId: existingItem?.id,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This Item ID is already in use.'),
        ),
      );
      return;
    }

    if (widget.store.isCodeTaken(
      code,
      exceptId: existingItem?.id,
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This Item Code is already in use.'),
        ),
      );
      return;
    }

    final item = MenuItemModel(
      id: id,
      itemCode: code,
      name: nameController.text.trim(),
      category: category,
      price: double.parse(priceController.text.trim()),
      isAvailable: available,
      isArchived: existingItem?.isArchived ?? false,
    );

    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text(
        isEditing ? 'Edit Menu Item' : 'Add Menu Item',
        style: const TextStyle(
          color: primaryGreen,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: 430,
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _formField(
                  controller: idController,
                  label: 'Item ID',
                  hint: 'Example: MENU013',
                  enabled: !isEditing,
                ),
                const SizedBox(height: 14),
                _formField(
                  controller: codeController,
                  label: 'Item Code',
                  hint: 'Example: PANEER002',
                ),
                const SizedBox(height: 14),
                _formField(
                  controller: nameController,
                  label: 'Item Name',
                  hint: 'Enter item name',
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: _inputDecoration('Category'),
                  items: categories
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => category = value);
                    }
                  },
                ),
                const SizedBox(height: 14),
                _formField(
                  controller: priceController,
                  label: 'Price (₹)',
                  hint: 'Enter price',
                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Available for billing'),
                  value: available,
                  activeThumbColor: primaryGreen,
                  onChanged: (value) {
                    setState(() => available = value);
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
          child: const Text(
            'Cancel',
            style: TextStyle(color: Colors.grey),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: _save,
          child: Text(
            isEditing ? 'Save Changes' : 'Add Item',
          ),
        ),
      ],
    );
  }
}

// ======================================================
// EDIT PRICE DIALOG
// ======================================================

class _PriceDialog extends StatefulWidget {
  final double initialPrice;

  const _PriceDialog({
    required this.initialPrice,
  });

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  static const Color primaryGreen = Color(0xFF263A35);

  late final TextEditingController controller;

  @override
  void initState() {
    super.initState();

    controller = TextEditingController(
      text: widget.initialPrice.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  InputDecoration _decoration() {
    return InputDecoration(
      labelText: 'New Price (₹)',
      filled: true,
      fillColor: const Color(0xFFFAFAF7),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: primaryGreen,
        ),
      ),
    );
  }

  void _updatePrice() {
    final price = double.tryParse(controller.text.trim());

    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid price.'),
        ),
      );
      return;
    }

    Navigator.of(context).pop(price);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'Edit Price',
        style: TextStyle(color: primaryGreen),
      ),
      content: TextField(
        controller: controller,
        keyboardType:
            const TextInputType.numberWithOptions(
          decimal: true,
        ),
        decoration: _decoration(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
          ),
          onPressed: _updatePrice,
          child: const Text('Update Price'),
        ),
      ],
    );
  }
}
