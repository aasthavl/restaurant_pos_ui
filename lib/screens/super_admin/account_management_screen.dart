
import 'package:flutter/material.dart';

import '../../core/app_colors.dart';
import '../../services/account_store.dart';
import '../../services/branch_store.dart';

class AccountManagementScreen extends StatefulWidget {
  const AccountManagementScreen({super.key});

  @override
  State<AccountManagementScreen> createState() =>
      _AccountManagementScreenState();
}

class _AccountManagementScreenState
    extends State<AccountManagementScreen> {
  @override
  void initState() {
    super.initState();
    AccountStore.accounts.addListener(_refresh);
    BranchStore.branches.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AccountStore.accounts.removeListener(_refresh);
    BranchStore.branches.removeListener(_refresh);
    super.dispose();
  }

  int get activeCount =>
      AccountStore.accounts.value.where((a) => a.isActive).length;

  Future<void> _openCreateAccountDialog() async {
    if (BranchStore.branches.value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please create a branch before creating an account.'),
        ),
      );
      return;
    }

    final created = await showDialog<bool>(
      context: context,
      builder: (_) => const CreateAccountDialog(),
    );

    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created successfully.')),
      );
    }
  }

  void _toggleAccount(UserAccount account) {
    final action = account.isActive ? 'Deactivate' : 'Activate';

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('$action Account'),
        content: Text(
          'Are you sure you want to $action the account "${account.username}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: account.isActive
                  ? AppColors.error
                  : AppColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              AccountStore.updateAccountStatus(
                account.id,
                !account.isActive,
              );
              Navigator.pop(dialogContext);
            },
            child: Text(action),
          ),
        ],
      ),
    );
  }

  String _branchName(String? branchId) {
    if (branchId == null) return 'All Branches';

    for (final branch in BranchStore.branches.value) {
      if (branch.id == branchId) return branch.name;
    }

    return 'Branch unavailable';
  }

  Widget _summaryCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 21),
                const Spacer(),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _accountCard(UserAccount account) {
    final roleColor = account.role == 'Super Admin'
        ? const Color(0xFFD58B60)
        : account.role == 'Admin'
            ? AppColors.primary
            : AppColors.success;

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: roleColor.withValues(alpha: 0.12),
            child: Icon(
              Icons.person_outline,
              color: roleColor,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.username,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  account.role,
                  style: TextStyle(
                    color: roleColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Branch: ${_branchName(account.branchId)}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: (account.isActive
                          ? AppColors.success
                          : AppColors.error)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  account.isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    color: account.isActive
                        ? AppColors.success
                        : AppColors.error,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              PopupMenuButton<String>(
                tooltip: 'Account actions',
                onSelected: (_) => _toggleAccount(account),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'status',
                    child: Text(
                      account.isActive
                          ? 'Deactivate account'
                          : 'Activate account',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allAccounts = AccountStore.accounts.value;

    return Container(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Account Management',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Create and manage login accounts',
                        style: TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _openCreateAccountDialog,
                  icon: const Icon(Icons.add, size: 19),
                  label: const Text('Create Account'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 17,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                _summaryCard(
                  'Total Accounts',
                  '${allAccounts.length}',
                  Icons.people_outline,
                  AppColors.primary,
                ),
                const SizedBox(width: 12),
                _summaryCard(
                  'Active Accounts',
                  '$activeCount',
                  Icons.check_circle_outline,
                  AppColors.success,
                ),
              ],
            ),
            const SizedBox(height: 26),
            const Text(
              'Login Accounts',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),
            if (allAccounts.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(30),
                  child: Text('No accounts have been created yet.'),
                ),
              )
            else
              ...allAccounts.map(_accountCard),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// CREATE ACCOUNT DIALOG
// ======================================================

class CreateAccountDialog extends StatefulWidget {
  const CreateAccountDialog({super.key});

  @override
  State<CreateAccountDialog> createState() =>
      _CreateAccountDialogState();
}

class _CreateAccountDialogState extends State<CreateAccountDialog> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final List<String> roles = [
    'Cashier',
  ];

  String selectedRole = 'Cashier';
  String? selectedBranchId;
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();

    final branches = BranchStore.branches.value;
    if (branches.isNotEmpty) {
      selectedBranchId = branches.first.id;
    }
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  InputDecoration _decoration(
    String hint,
    IconData icon, {
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, size: 19),
      suffixIcon: suffix,
      filled: true,
      fillColor: AppColors.background,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 13,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: AppColors.primary),
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    );
  }

  void _createAccount() {
    final username = usernameController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    if (username.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showMessage('Please fill in all the fields.');
      return;
    }

    if (username.contains(' ')) {
      _showMessage('Username cannot contain spaces.');
      return;
    }

    if (AccountStore.usernameExists(username)) {
      _showMessage('This username already exists. Choose another one.');
      return;
    }

    if (password.length < 4) {
      _showMessage('Password must contain at least 4 characters.');
      return;
    }

    if (password != confirmPassword) {
      _showMessage('Passwords do not match.');
      return;
    }

    final assignedBranchId =
        selectedRole == 'Super Admin' ? null : selectedBranchId;

    if (selectedRole != 'Super Admin' && assignedBranchId == null) {
      _showMessage('Please select a branch for this account.');
      return;
    }

    AccountStore.addAccount(
      username: username,
      password: password,
      role: selectedRole,
      branchId: assignedBranchId,
    );

    Navigator.pop(context, true);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: const Text(
        'Create Login Account',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _fieldLabel('Username'),
              TextField(
                controller: usernameController,
                decoration: _decoration(
                  'Enter username',
                  Icons.person_outline,
                ),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Password'),
              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                decoration: _decoration(
                  'Enter password',
                  Icons.lock_outline,
                  suffix: IconButton(
                    onPressed: () {
                      setState(() {
                        obscurePassword = !obscurePassword;
                      });
                    },
                    icon: Icon(
                      obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Confirm Password'),
              TextField(
                controller: confirmPasswordController,
                obscureText: obscureConfirmPassword,
                decoration: _decoration(
                  'Re-enter password',
                  Icons.lock_outline,
                  suffix: IconButton(
                    onPressed: () {
                      setState(() {
                        obscureConfirmPassword =
                            !obscureConfirmPassword;
                      });
                    },
                    icon: Icon(
                      obscureConfirmPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _fieldLabel('Account Role'),
              DropdownButtonFormField<String>(
                value: selectedRole,
                isExpanded: true,
                decoration: _decoration(
                  'Select role',
                  Icons.work_outline,
                ),
                items: roles.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Text(role),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      selectedRole = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              _fieldLabel('Branch Assignment'),
              if (selectedRole == 'Super Admin')
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.public, size: 19),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text('All Branches'),
                      ),
                    ],
                  ),
                )
              else
                ValueListenableBuilder(
                  valueListenable: BranchStore.branches,
                  builder: (context, branches, _) {
                    if (branches.isEmpty) {
                      return const Text('No branches available.');
                    }

                    final validSelection = branches.any(
                      (branch) => branch.id == selectedBranchId,
                    );

                    if (!validSelection) {
                      selectedBranchId = branches.first.id;
                    }

                    return DropdownButtonFormField<String>(
                      value: selectedBranchId,
                      isExpanded: true,
                      decoration: _decoration(
                        'Select branch',
                        Icons.store_outlined,
                      ),
                      items: branches.map((branch) {
                        return DropdownMenuItem(
                          value: branch.id,
                          child: Text(branch.name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedBranchId = value;
                        });
                      },
                    );
                  },
                ),
              const SizedBox(height: 8),
              Text(
                selectedRole == 'Super Admin'
                    ? 'Super Admin accounts have access to all branches.'
                    : 'This account will be assigned to the selected branch.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'Cancel',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        ElevatedButton(
          onPressed: _createAccount,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: const Text('Create Account'),
        ),
      ],
    );
  }
}
