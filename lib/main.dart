
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_theme.dart';
import 'core/app_colors.dart';
import 'screens/cashier/billing_screen.dart';
import 'screens/cashier/bill_history_screen.dart';
import 'screens/cashier/attendance_screen.dart';
import 'screens/admin/admin_dashboard.dart';
import 'screens/cashier/refund_screen.dart';
import 'screens/admin/admin_bill_history_screen.dart';
import 'screens/admin/employees_screen.dart';
import 'screens/admin/branches_screen.dart';
import 'screens/admin/admin_attendance_screen.dart';

void main() {
  runApp(const RestaurantPOS());
}

enum UserRole {
  cashier,
  admin,
  superAdmin,
}

// ======================================================
// SESSION MANAGEMENT
// ======================================================

const String sessionUsernameKey = 'session_username';
const String sessionRoleKey = 'session_role';
const String sessionExpiryKey = 'session_expiry';

Future<void> saveSession(String username, UserRole role) async {
  final prefs = await SharedPreferences.getInstance();

  final expiryDate = DateTime.now().add(
    const Duration(days: 30),
  );

  String roleValue;

  switch (role) {
    case UserRole.cashier:
      roleValue = 'cashier';
      break;
    case UserRole.admin:
      roleValue = 'admin';
      break;
    case UserRole.superAdmin:
      roleValue = 'superAdmin';
      break;
  }

  await prefs.setString(sessionUsernameKey, username);
  await prefs.setString(sessionRoleKey, roleValue);
  await prefs.setInt(
    sessionExpiryKey,
    expiryDate.millisecondsSinceEpoch,
  );
}

Future<UserRole?> getSavedSession() async {
  final prefs = await SharedPreferences.getInstance();

  final username = prefs.getString(sessionUsernameKey);
  final savedRole = prefs.getString(sessionRoleKey);
  final expiry = prefs.getInt(sessionExpiryKey);

  if (username == null || savedRole == null || expiry == null) {
    return null;
  }

  if (DateTime.now().millisecondsSinceEpoch > expiry) {
    await clearSession();
    return null;
  }

  switch (savedRole) {
    case 'cashier':
      return UserRole.cashier;

    case 'admin':
      return UserRole.admin;

    case 'superAdmin':
      return UserRole.superAdmin;

    default:
      await clearSession();
      return null;
  }
}

Future<void> clearSession() async {
  final prefs = await SharedPreferences.getInstance();

  await prefs.remove(sessionUsernameKey);
  await prefs.remove(sessionRoleKey);
  await prefs.remove(sessionExpiryKey);
}

// ======================================================
// SESSION CHECK SCREEN
// ======================================================

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  late Future<UserRole?> sessionFuture;

  @override
  void initState() {
    super.initState();
    sessionFuture = getSavedSession();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserRole?>(
      future: sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return const LoginScreen();
        }

        final role = snapshot.data;

        if (role != null) {
          return POSHomeScreen(role: role);
        }

        return const LoginScreen();
      },
    );
  }
}

// ======================================================
// MAIN APPLICATION
// ======================================================

class RestaurantPOS extends StatelessWidget {
  const RestaurantPOS({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Restaurant POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SessionGate(),
    );
  }
}

// ======================================================
// LOGIN SCREEN
// ======================================================

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final usernameController = TextEditingController();
  final passwordController = TextEditingController();

  bool obscurePassword = true;
  String? errorMessage;
  bool isLoading = false;

  Future<void> login() async {
    String username =
        usernameController.text.trim().toLowerCase();
    String password = passwordController.text;

    if (username.isEmpty || password.isEmpty) {
      setState(() {
        errorMessage = 'Please enter username and password.';
      });
      return;
    }

    UserRole? role;

    if (username == 'cashier') {
      role = UserRole.cashier;
    } else if (username == 'admin') {
      role = UserRole.admin;
    } else if (username == 'superadmin') {
      role = UserRole.superAdmin;
    }

    if (role == null || password != '1234') {
      setState(() {
        errorMessage = 'Invalid username or password.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      await saveSession(username, role);

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => POSHomeScreen(role: role!),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage =
            'Unable to save login session. Please try again.';
      });
    }
  }

  @override
  void dispose() {
    usernameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 420,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.restaurant_rounded,
                    size: 65,
                    color: AppColors.primary,
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Restaurant POS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Welcome back! Please sign in.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 36),
                  const Text(
                    'Username',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: usernameController,
                    decoration: const InputDecoration(
                      hintText: 'Enter username',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Password',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    decoration: InputDecoration(
                      hintText: 'Enter password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            obscurePassword = !obscurePassword;
                          });
                        },
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_off
                              : Icons.visibility,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (errorMessage != null)
                    Text(
                      errorMessage!,
                      style: const TextStyle(
                        color: AppColors.error,
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              'LOGIN',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'DEMO ACCOUNTS',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Cashier: cashier / 1234\n'
                    'Admin: admin / 1234\n'
                    'Super Admin: superadmin / 1234',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      height: 1.7,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// MAIN POS SCREEN
// ======================================================

class POSHomeScreen extends StatefulWidget {
  final UserRole role;

  const POSHomeScreen({
    super.key,
    required this.role,
  });

  @override
  State<POSHomeScreen> createState() => _POSHomeScreenState();
}

class _POSHomeScreenState extends State<POSHomeScreen> {
  int selectedIndex = 0;

  // ======================================================
  // NAVIGATION
  // ======================================================

  void navigateTo(int index) {
    if (index == selectedIndex) return;

    setState(() {
      selectedIndex = index;
    });
  }

  // Phone Back always returns to Home.
  void handlePhoneBack() {
    if (selectedIndex == 0) return;

    setState(() {
      selectedIndex = 0;
    });
  }

  String get roleName {
    switch (widget.role) {
      case UserRole.cashier:
        return 'Cashier';
      case UserRole.admin:
        return 'Admin';
      case UserRole.superAdmin:
        return 'Super Admin';
    }
  }

  // ======================================================
  // LOGOUT
  // ======================================================

  Future<void> logout() async {
    await clearSession();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  // ======================================================
  // NAVIGATION MENU
  // ======================================================

  List<Map<String, dynamic>> get menuItems {
    if (widget.role == UserRole.cashier) {
      return [
        {'name': 'Home', 'icon': Icons.home_outlined},
        {'name': 'Billing', 'icon': Icons.receipt_long_outlined},
        {'name': 'Bill History', 'icon': Icons.history},
        {'name': 'Refund', 'icon': Icons.assignment_return_outlined},
        {'name': 'Attendance', 'icon': Icons.access_time},
      ];
    }

    if (widget.role == UserRole.admin) {
      return [
        {'name': 'Dashboard', 'icon': Icons.dashboard_outlined},
        {'name': 'Branches', 'icon': Icons.store_outlined},
        {'name': 'Bills', 'icon': Icons.receipt_long_outlined},
        {'name': 'Attendance', 'icon': Icons.access_time},
        {'name': 'Employees', 'icon': Icons.people_outline},
        {'name': 'Expenses', 'icon': Icons.payments_outlined},
        {'name': 'Reports', 'icon': Icons.bar_chart},
        {'name': 'Account', 'icon': Icons.person_outline},
      ];
    }

    return [
      {'name': 'Dashboard', 'icon': Icons.dashboard_outlined},
      {'name': 'Branches', 'icon': Icons.store_outlined},
      {'name': 'Billing', 'icon': Icons.point_of_sale},
      {'name': 'Bill History', 'icon': Icons.history},
      {'name': 'Menu', 'icon': Icons.restaurant_menu},
      {'name': 'Accounts', 'icon': Icons.manage_accounts},
      {'name': 'Employees', 'icon': Icons.people_outline},
      {'name': 'Attendance', 'icon': Icons.access_time},
      {'name': 'Expenses', 'icon': Icons.payments_outlined},
      {'name': 'Reports', 'icon': Icons.bar_chart},
      {'name': 'Audit Log', 'icon': Icons.fact_check_outlined},
      {'name': 'Account', 'icon': Icons.person_outline},
    ];
  }

  String get pageTitle {
    return menuItems[selectedIndex]['name'];
  }

  // ======================================================
  // MAIN BUILD
  // ======================================================

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && selectedIndex != 0) {
          handlePhoneBack();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            pageTitle,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  'Online  •  $roleName',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        drawer: Drawer(
          child: SafeArea(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  color: AppColors.primary,
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.restaurant,
                        color: Colors.white,
                        size: 38,
                      ),
                      SizedBox(height: 14),
                      Text(
                        'RESTAURANT POS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Branch Management System',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: menuItems.length,
                    itemBuilder: (context, index) {
                      return ListTile(
                        selected: selectedIndex == index,
                        selectedTileColor:
                            AppColors.primary.withValues(alpha: 0.10),
                        leading: Icon(menuItems[index]['icon']),
                        title: Text(menuItems[index]['name']),
                        onTap: () {
                          navigateTo(index);
                          Navigator.pop(context);
                        },
                      );
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(
                    Icons.logout,
                    color: AppColors.error,
                  ),
                  title: const Text('Logout'),
                  onTap: logout,
                ),
              ],
            ),
          ),
        ),

        // ==================================================
        // SCREEN SELECTION
        // ==================================================

        
body: selectedIndex == 0 && widget.role == UserRole.admin
    ? AdminDashboard(
        onPhoneBack: handlePhoneBack,
      )
    : selectedIndex == 0
        ? buildDashboard()
        : (widget.role == UserRole.admin &&
                selectedIndex == 1)
            ? const BranchesScreen()
            : ((widget.role == UserRole.cashier &&
                        selectedIndex == 1) ||
                    (widget.role == UserRole.superAdmin &&
                        selectedIndex == 2))
                ? const BillingScreen()
                : (widget.role == UserRole.admin &&
                        selectedIndex == 2)
                    ? const AdminBillHistoryScreen()
                    : (widget.role == UserRole.admin &&
                            selectedIndex == 4)
                        ? const EmployeesScreen()
                        : ((widget.role == UserRole.cashier &&
                                    selectedIndex == 2) ||
                                (widget.role == UserRole.superAdmin &&
                                    selectedIndex == 3))
                            ? const BillHistoryScreen()
                            : (widget.role == UserRole.cashier &&
                                    selectedIndex == 3)
                                ? const RefundScreen()
                                :(widget.role == UserRole.admin &&
                                    selectedIndex == 3)
                                ? const AdminAttendanceScreen()
                                : (widget.role == UserRole.cashier &&
                                        selectedIndex == 4)
                                    ? const AttendanceScreen()
                                    : buildPlaceholder(),

      ),
    );
  }

  // ======================================================
  // DASHBOARD
  // ======================================================

  Widget buildDashboard() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hello, $roleName!',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Welcome to your restaurant workspace.',
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 22),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const Icon(
                    Icons.store,
                    color: AppColors.accent,
                    size: 30,
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Current Branch',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Main Branch',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          if (widget.role == UserRole.cashier)
            buildCashierDashboard(),
          if (widget.role == UserRole.admin)
            buildAdminDashboard(),
          if (widget.role == UserRole.superAdmin)
            buildSuperAdminDashboard(),
        ],
      ),
    );
  }

  // ======================================================
  // CURRENT DATE CARD
  // ======================================================

  Widget currentDateCard() {
    final now = DateTime.now();

    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    final formattedDate =
        '${weekdays[now.weekday - 1]}, '
        '${now.day} ${months[now.month - 1]} ${now.year}';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 23,
              backgroundColor:
                  AppColors.accent.withValues(alpha: 0.15),
              child: const Icon(
                Icons.calendar_month_outlined,
                color: AppColors.primary,
                size: 25,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Present Date',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // CASHIER DASHBOARD
  // ======================================================

  Widget buildCashierDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // CURRENT DATE
        currentDateCard(),

        const SizedBox(height: 20),

        // START NEW BILL
        SizedBox(
          width: double.infinity,
          height: 100,
          child: ElevatedButton.icon(
            onPressed: () {
              navigateTo(1);
            },
            icon: const Icon(Icons.add_shopping_cart, size: 28),
            label: const Text(
              'START NEW BILL',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),

        const SizedBox(height: 20),

        // ATTENDANCE AND BILL HISTORY SHORTCUTS
        Row(
          children: [
            Expanded(
              child: dashboardCard(
                'Attendance',
                'Mark IN / OUT',
                Icons.access_time,
                onTap: () {
                  navigateTo(4);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: dashboardCard(
                'Bill History',
                'View recent bills',
                Icons.history,
                onTap: () {
                  navigateTo(2);
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        // SYSTEM STATUS
        const Text(
          'System Status',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        const Card(
          child: ListTile(
            leading: Icon(
              Icons.cloud_done,
              color: AppColors.success,
            ),
            title: Text('Online'),
            subtitle: Text('All changes synchronized'),
          ),
        ),
      ],
    );
  }

  // ======================================================
  // ADMIN DASHBOARD (OLD PLACEHOLDER)
  // ======================================================

  Widget buildAdminDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Business Overview',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 14),
        dashboardCard('Total Sales', '₹24,500', Icons.currency_rupee),
        dashboardCard('Expenses', '₹8,200', Icons.payments_outlined),
        dashboardCard('Employees', '18 Active', Icons.people_outline),
        dashboardCard('Branches', '4 Branches', Icons.store_outlined),
      ],
    );
  }

  // ======================================================
  // SUPER ADMIN DASHBOARD
  // ======================================================

  Widget buildSuperAdminDashboard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Business Overview',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 14),
        dashboardCard('Total Sales', '₹85,400', Icons.currency_rupee),
        dashboardCard('Total Branches', '4 Branches', Icons.store),
        dashboardCard('Active Accounts', '26 Accounts', Icons.people),
        dashboardCard('Audit Log', 'View activities', Icons.fact_check),
      ],
    );
  }

  // ======================================================
  // DASHBOARD CARD
  // ======================================================

  Widget dashboardCard(
    String title,
    String value,
    IconData icon, {
    VoidCallback? onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    AppColors.accent.withValues(alpha: 0.15),
                child: Icon(
                  icon,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }

  // ======================================================
  // PLACEHOLDER SCREENS
  // ======================================================

  Widget buildPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.construction,
            size: 55,
            color: AppColors.accent,
          ),
          const SizedBox(height: 16),
          Text(
            '$pageTitle Screen',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'This screen will be developed in the next steps.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
