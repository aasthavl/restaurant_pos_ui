
import 'package:flutter/material.dart';
import '../models/menu_item_model.dart';
import 'audit_log_store.dart';

class MenuStore {
  MenuStore._();

  static final MenuStore instance = MenuStore._();

  final ValueNotifier<List<MenuItemModel>> items =
      ValueNotifier<List<MenuItemModel>>([
    const MenuItemModel(
      id: 'MENU001',
      itemCode: 'PANEER001',
      name: 'Paneer Butter Masala',
      category: 'Main Course',
      price: 220,
    ),
    const MenuItemModel(
      id: 'MENU002',
      itemCode: 'BIRYANI001',
      name: 'Veg Biryani',
      category: 'Rice',
      price: 180,
    ),
    const MenuItemModel(
      id: 'MENU003',
      itemCode: 'BIRYANI002',
      name: 'Chicken Biryani',
      category: 'Rice',
      price: 240,
    ),
    const MenuItemModel(
      id: 'MENU004',
      itemCode: 'NAAN001',
      name: 'Butter Naan',
      category: 'Breads',
      price: 45,
    ),
    const MenuItemModel(
      id: 'MENU005',
      itemCode: 'NAAN002',
      name: 'Garlic Naan',
      category: 'Breads',
      price: 60,
    ),
    const MenuItemModel(
      id: 'MENU006',
      itemCode: 'DAL001',
      name: 'Dal Tadka',
      category: 'Main Course',
      price: 160,
    ),
    const MenuItemModel(
      id: 'MENU007',
      itemCode: 'DOSA001',
      name: 'Masala Dosa',
      category: 'Snacks',
      price: 120,
    ),
    const MenuItemModel(
      id: 'MENU008',
      itemCode: 'SANDWICH001',
      name: 'Veg Sandwich',
      category: 'Snacks',
      price: 100,
    ),
    const MenuItemModel(
      id: 'MENU009',
      itemCode: 'DRINK001',
      name: 'Fresh Lime Soda',
      category: 'Drinks',
      price: 70,
    ),
    const MenuItemModel(
      id: 'MENU010',
      itemCode: 'DRINK002',
      name: 'Cold Coffee',
      category: 'Drinks',
      price: 110,
    ),
    const MenuItemModel(
      id: 'MENU011',
      itemCode: 'DESSERT001',
      name: 'Gulab Jamun',
      category: 'Desserts',
      price: 80,
    ),
    const MenuItemModel(
      id: 'MENU012',
      itemCode: 'DESSERT002',
      name: 'Ice Cream',
      category: 'Desserts',
      price: 90,
    ),
  ]);

  List<MenuItemModel> get activeItems =>
      items.value.where((item) => !item.isArchived).toList();

  List<MenuItemModel> get archivedItems =>
      items.value.where((item) => item.isArchived).toList();

  bool isIdTaken(String id, {String? exceptId}) {
    return items.value.any(
      (item) =>
          item.id.toLowerCase() == id.trim().toLowerCase() &&
          item.id != exceptId,
    );
  }

  bool isCodeTaken(String code, {String? exceptId}) {
    return items.value.any(
      (item) =>
          item.itemCode.toLowerCase() == code.trim().toLowerCase() &&
          item.id != exceptId,
    );
  }

  void addItem(MenuItemModel item) {
    if (isIdTaken(item.id) || isCodeTaken(item.itemCode)) {
      throw Exception('Item ID or Item Code already exists.');
    }

    items.value = [...items.value, item];

    AuditLogStore.record(
      action: 'Menu Item Added',
      entity: 'Menu Item',
      entityId: item.id,
      oldValue: 'N/A',
      newValue:
          'Name: ${item.name}, Code: ${item.itemCode}, '
          'Category: ${item.category}, Price: ₹${item.price}',
    );
  }

  void updateItem(MenuItemModel updatedItem) {
    final duplicateId =
        isIdTaken(updatedItem.id, exceptId: updatedItem.id);
    final duplicateCode =
        isCodeTaken(updatedItem.itemCode, exceptId: updatedItem.id);

    if (duplicateId || duplicateCode) {
      throw Exception('Item ID or Item Code already exists.');
    }

    final oldItem = items.value.cast<MenuItemModel?>().firstWhere(
          (item) => item?.id == updatedItem.id,
          orElse: () => null,
        );

    if (oldItem == null) {
      throw Exception('Menu item not found.');
    }

    items.value = items.value.map((item) {
      return item.id == updatedItem.id ? updatedItem : item;
    }).toList();

    final changes = <String>[];

    if (oldItem.name != updatedItem.name) {
      changes.add('Name: ${oldItem.name} → ${updatedItem.name}');
    }
    if (oldItem.itemCode != updatedItem.itemCode) {
      changes.add('Code: ${oldItem.itemCode} → ${updatedItem.itemCode}');
    }
    if (oldItem.category != updatedItem.category) {
      changes.add(
        'Category: ${oldItem.category} → ${updatedItem.category}',
      );
    }
    if (oldItem.price != updatedItem.price) {
      changes.add(
        'Price: ₹${oldItem.price} → ₹${updatedItem.price}',
      );
    }
    if (oldItem.isAvailable != updatedItem.isAvailable) {
      changes.add(
        'Availability: ${oldItem.isAvailable ? 'Available' : 'Unavailable'}'
        ' → ${updatedItem.isAvailable ? 'Available' : 'Unavailable'}',
      );
    }
    if (oldItem.isArchived != updatedItem.isArchived) {
      changes.add(
        'Status: ${oldItem.isArchived ? 'Archived' : 'Active'}'
        ' → ${updatedItem.isArchived ? 'Archived' : 'Active'}',
      );
    }

    if (changes.isNotEmpty) {
      AuditLogStore.record(
        action: 'Menu Item Updated',
        entity: 'Menu Item',
        entityId: updatedItem.id,
        oldValue: 'Previous details: ${oldItem.name}, '
            '${oldItem.category}, ₹${oldItem.price}',
        newValue: changes.join(', '),
      );
    }
  }

  void updatePrice(String id, double newPrice) {
    final oldItem = items.value.cast<MenuItemModel?>().firstWhere(
          (item) => item?.id == id,
          orElse: () => null,
        );

    if (oldItem == null) return;
    if (oldItem.price == newPrice) return;

    items.value = items.value.map((item) {
      if (item.id == id) {
        return item.copyWith(price: newPrice);
      }
      return item;
    }).toList();

    AuditLogStore.record(
      action: 'Price Updated',
      entity: 'Menu Item',
      entityId: id,
      oldValue: 'Price: ₹${oldItem.price}',
      newValue: 'Price: ₹$newPrice',
    );
  }

  void archiveItem(String id) {
    final oldItem = items.value.cast<MenuItemModel?>().firstWhere(
          (item) => item?.id == id,
          orElse: () => null,
        );

    if (oldItem == null || oldItem.isArchived) return;

    items.value = items.value.map((item) {
      if (item.id == id) {
        return item.copyWith(isArchived: true);
      }
      return item;
    }).toList();

    AuditLogStore.record(
      action: 'Item Archived',
      entity: 'Menu Item',
      entityId: id,
      oldValue: 'Status: Active',
      newValue: 'Status: Archived',
    );
  }

  void restoreItem(String id) {
    final oldItem = items.value.cast<MenuItemModel?>().firstWhere(
          (item) => item?.id == id,
          orElse: () => null,
        );

    if (oldItem == null || !oldItem.isArchived) return;

    items.value = items.value.map((item) {
      if (item.id == id) {
        return item.copyWith(isArchived: false);
      }
      return item;
    }).toList();

    AuditLogStore.record(
      action: 'Item Restored',
      entity: 'Menu Item',
      entityId: id,
      oldValue: 'Status: Archived',
      newValue: 'Status: Active',
    );
  }

  void setAvailability(String id, bool available) {
    final oldItem = items.value.cast<MenuItemModel?>().firstWhere(
          (item) => item?.id == id,
          orElse: () => null,
        );

    if (oldItem == null || oldItem.isAvailable == available) return;

    items.value = items.value.map((item) {
      if (item.id == id) {
        return item.copyWith(isAvailable: available);
      }
      return item;
    }).toList();

    AuditLogStore.record(
      action: 'Availability Changed',
      entity: 'Menu Item',
      entityId: id,
      oldValue:
          'Availability: ${oldItem.isAvailable ? 'Available' : 'Unavailable'}',
      newValue:
          'Availability: ${available ? 'Available' : 'Unavailable'}',
    );
  }
}
