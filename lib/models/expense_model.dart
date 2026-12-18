
class ExpenseModel {
  final String id;
  final String branch;
  final String category;
  final double amount;
  final DateTime date;

  const ExpenseModel({
    required this.id,
    required this.branch,
    required this.category,
    required this.amount,
    required this.date,
  });
}
