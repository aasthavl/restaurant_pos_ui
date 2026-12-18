
import 'package:flutter/material.dart';
import '../models/expense_model.dart';

class ExpenseStore {
  static final ValueNotifier<List<ExpenseModel>> expenses =
      ValueNotifier<List<ExpenseModel>>(_demoExpenses());

  static List<ExpenseModel> _demoExpenses() {
    final today = DateUtils.dateOnly(DateTime.now());

    return [
      ExpenseModel(
        id: 'EXP001',
        branch: 'Main Branch',
        category: 'Electricity',
        amount: 2500,
        date: today.subtract(const Duration(days: 1)),
      ),
      ExpenseModel(
        id: 'EXP002',
        branch: 'Andheri Branch',
        category: 'Raw Materials',
        amount: 4200,
        date: today.subtract(const Duration(days: 2)),
      ),
      ExpenseModel(
        id: 'EXP003',
        branch: 'Bandra Branch',
        category: 'Maintenance',
        amount: 1800,
        date: today.subtract(const Duration(days: 3)),
      ),
      ExpenseModel(
        id: 'EXP004',
        branch: 'Powai Branch',
        category: 'Packaging',
        amount: 1200,
        date: today.subtract(const Duration(days: 4)),
      ),
      ExpenseModel(
        id: 'EXP005',
        branch: 'Main Branch',
        category: 'Rent',
        amount: 12000,
        date: today.subtract(const Duration(days: 5)),
      ),
      ExpenseModel(
        id: 'EXP006',
        branch: 'Andheri Branch',
        category: 'Transportation',
        amount: 950,
        date: today.subtract(const Duration(days: 6)),
      ),
      ExpenseModel(
        id: 'EXP007',
        branch: 'Bandra Branch',
        category: 'Staff Expenses',
        amount: 3000,
        date: today.subtract(const Duration(days: 7)),
      ),
      ExpenseModel(
        id: 'EXP008',
        branch: 'Powai Branch',
        category: 'Raw Materials',
        amount: 2950,
        date: today.subtract(const Duration(days: 8)),
      ),
    ];
  }

  static void addExpense(ExpenseModel expense) {
    expenses.value = [...expenses.value, expense];
  }

  static void updateExpense(ExpenseModel updatedExpense) {
    expenses.value = expenses.value.map((expense) {
      return expense.id == updatedExpense.id
          ? updatedExpense
          : expense;
    }).toList();
  }
}
