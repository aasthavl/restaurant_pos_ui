
class MenuItemModel {
  final String id;
  final String itemCode;
  final String name;
  final String category;
  final double price;
  final String? imageUrl;
  final bool isAvailable;
  final bool isArchived;

  const MenuItemModel({
    required this.id,
    this.itemCode = '',
    required this.name,
    required this.category,
    required this.price,
    this.imageUrl,
    this.isAvailable = true,
    this.isArchived = false,
  });

  MenuItemModel copyWith({
    String? id,
    String? itemCode,
    String? name,
    String? category,
    double? price,
    String? imageUrl,
    bool? isAvailable,
    bool? isArchived,
  }) {
    return MenuItemModel(
      id: id ?? this.id,
      itemCode: itemCode ?? this.itemCode,
      name: name ?? this.name,
      category: category ?? this.category,
      price: price ?? this.price,
      imageUrl: imageUrl ?? this.imageUrl,
      isAvailable: isAvailable ?? this.isAvailable,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
