
import 'package:flutter/foundation.dart';



class UserAccount {
  final String id;
  final String username;
  final String password;
  final String role;
  final String? branchId;
  bool isActive;

  UserAccount({
    required this.id,
    required this.username,
    required this.password,
    required this.role,
    this.branchId,
    this.isActive = true,
  });
}

class AccountStore {
  AccountStore._();

  static final ValueNotifier<List<UserAccount>> accounts =
      ValueNotifier<List<UserAccount>>([
    UserAccount(
      id: 'ACC001',
      username: 'cashier',
      password: '1234',
      role: 'Cashier',
      branchId: 'main_branch',
    ),
    UserAccount(
      id: 'ACC002',
      username: 'admin',
      password: '1234',
      role: 'Admin',
      branchId: 'main_branch',
    ),
    UserAccount(
      id: 'ACC003',
      username: 'superadmin',
      password: '1234',
      role: 'Super Admin',
    ),
  ]);

  static int _nextAccountNumber = 4;

  static UserAccount? authenticate(String username, String password) {
    final enteredUsername = username.trim().toLowerCase();

    for (final account in accounts.value) {
      if (account.username.toLowerCase() == enteredUsername &&
          account.password == password &&
          account.isActive) {
        return account;
      }
    }

    return null;
  }

  static bool usernameExists(String username) {
    final enteredUsername = username.trim().toLowerCase();

    return accounts.value.any(
      (account) => account.username.toLowerCase() == enteredUsername,
    );
  }

  static void addAccount({
    required String username,
    required String password,
    required String role,
    String? branchId,
  }) {
    final account = UserAccount(
      id: 'ACC${_nextAccountNumber.toString().padLeft(3, '0')}',
      username: username.trim(),
      password: password,
      role: role,
      branchId: branchId,
    );

    _nextAccountNumber++;
    accounts.value = [...accounts.value, account];
  }

  static void updateAccountStatus(String accountId, bool isActive) {
    final account = accounts.value.firstWhere(
      (account) => account.id == accountId,
    );

    account.isActive = isActive;
    accounts.value = List<UserAccount>.from(accounts.value);
  }
}
