
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

enum OrderType {
  dineIn,
  takeaway,
}

enum DiscountType {
  percentage,
  fixed,
}

enum TransactionType {
  sale,
  refund,
}

class BillItemModel {
  final String menuItemId;
  final String name;
  final double price;
  int quantity;
  String specialInstructions;

  BillItemModel({
    required this.menuItemId,
    required this.name,
    required this.price,
    this.quantity = 1,
    this.specialInstructions = '',
  });

  double get total => price * quantity;

  Map<String, dynamic> toJson() {
    return {
      'menuItemId': menuItemId,
      'name': name,
      'price': price,
      'quantity': quantity,
      'specialInstructions': specialInstructions,
    };
  }

  factory BillItemModel.fromJson(Map<String, dynamic> json) {
    return BillItemModel(
      menuItemId: json['menuItemId'] ?? '',
      name: json['name'] ?? '',
      price: (json['price'] as num).toDouble(),
      quantity: (json['quantity'] as num).toInt(),
      specialInstructions: json['specialInstructions'] ?? '',
    );
  }
}

class BillModel {
  final String billNumber;
  final DateTime createdAt;
  final OrderType orderType;
  final List<BillItemModel> items;

  final DiscountType? discountType;
  final double discountValue;
  final String billingOutcome;

  // Transaction information
  final TransactionType transactionType;
  final String? originalBillNumber;

  // Branch and cashier information
  final String branchId;
  final String branchName;
  final String createdBy;

  BillModel({
    required this.billNumber,
    required this.createdAt,
    required this.orderType,
    required this.items,
    this.discountType,
    this.discountValue = 0,
    this.billingOutcome = 'Save Only',
    this.transactionType = TransactionType.sale,
    this.originalBillNumber,
    this.branchId = 'main_branch',
    this.branchName = 'Main Branch',
    this.createdBy = 'cashier',
  });

  double get subtotal {
    return items.fold(0, (sum, item) => sum + item.total);
  }

  double get discountAmount {
    if (discountType == null || discountValue <= 0) {
      return 0;
    }

    if (discountType == DiscountType.percentage) {
      return (subtotal * discountValue / 100)
          .clamp(0.0, subtotal)
          .toDouble();
    }

    return discountValue.clamp(0.0, subtotal).toDouble();
  }

  double get grandTotal => subtotal - discountAmount;

  int get totalQuantity {
    return items.fold(0, (sum, item) => sum + item.quantity);
  }

  bool get isRefund =>
      transactionType == TransactionType.refund;

  bool get isSale =>
      transactionType == TransactionType.sale;

  Map<String, dynamic> toJson() {
    return {
      'billNumber': billNumber,
      'createdAt': createdAt.toIso8601String(),
      'orderType': orderType.name,
      'items': items.map((item) => item.toJson()).toList(),
      'discountType': discountType?.name,
      'discountValue': discountValue,
      'billingOutcome': billingOutcome,
      'transactionType': transactionType.name,
      'originalBillNumber': originalBillNumber,
      'branchId': branchId,
      'branchName': branchName,
      'createdBy': createdBy,
    };
  }

  factory BillModel.fromJson(Map<String, dynamic> json) {
    return BillModel(
      billNumber: json['billNumber'] ?? '',
      createdAt: DateTime.parse(json['createdAt']),
      orderType: OrderType.values.firstWhere(
        (type) => type.name == json['orderType'],
        orElse: () => OrderType.dineIn,
      ),
      items: (json['items'] as List)
          .map(
            (item) => BillItemModel.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
      discountType: json['discountType'] == null
          ? null
          : DiscountType.values.firstWhere(
              (type) => type.name == json['discountType'],
              orElse: () => DiscountType.fixed,
            ),
      discountValue:
          (json['discountValue'] as num?)?.toDouble() ?? 0,
      billingOutcome: json['billingOutcome'] ?? 'Save Only',

      // Defaults preserve compatibility with previously saved bills.
      transactionType: TransactionType.values.firstWhere(
        (type) => type.name == json['transactionType'],
        orElse: () => TransactionType.sale,
      ),
      originalBillNumber: json['originalBillNumber'],
      branchId: json['branchId'] ?? 'main_branch',
      branchName: json['branchName'] ?? 'Main Branch',
      createdBy: json['createdBy'] ?? 'cashier',
    );
  }
}

// ======================================================
// LOCAL BILL STORAGE
// ======================================================

class BillStorage {
  static const String _storageKey = 'saved_pos_bills';

  static Future<void> saveBill(BillModel bill) async {
    final prefs = await SharedPreferences.getInstance();

    final savedBills = await getBills();

    // Prevent duplicate bill numbers.
    if (savedBills.any(
      (savedBill) => savedBill.billNumber == bill.billNumber,
    )) {
      throw Exception('This bill has already been saved.');
    }

    savedBills.add(bill);

    savedBills.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    final encodedBills = savedBills
        .map((savedBill) => jsonEncode(savedBill.toJson()))
        .toList();

    final success = await prefs.setStringList(
      _storageKey,
      encodedBills,
    );

    if (!success) {
      throw Exception('Unable to save bill on this device.');
    }
  }

  static Future<List<BillModel>> getBills() async {
    final prefs = await SharedPreferences.getInstance();

    final savedBills = prefs.getStringList(_storageKey) ?? [];

    final bills = savedBills.map((bill) {
      return BillModel.fromJson(
        Map<String, dynamic>.from(jsonDecode(bill)),
      );
    }).toList();

    bills.sort(
      (a, b) => b.createdAt.compareTo(a.createdAt),
    );

    return bills;
  }

  // Calculate how many units of an item have already been refunded.
  static Future<int> getRefundedQuantity({
    required String originalBillNumber,
    required String menuItemId,
  }) async {
    final bills = await getBills();

    int refundedQuantity = 0;

    for (final bill in bills) {
      if (bill.isRefund &&
          bill.originalBillNumber == originalBillNumber) {
        for (final item in bill.items) {
          if (item.menuItemId == menuItemId) {
            refundedQuantity += item.quantity;
          }
        }
      }
    }

    return refundedQuantity;
  }

  // Get all refunds linked to an original sale.
  static Future<List<BillModel>> getRefundsForBill(
    String originalBillNumber,
  ) async {
    final bills = await getBills();

    return bills.where((bill) {
      return bill.isRefund &&
          bill.originalBillNumber == originalBillNumber;
    }).toList();
  }
}
