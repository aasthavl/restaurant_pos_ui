
import 'package:flutter/foundation.dart';

class Employee {
  final String id;
  String name;
  String branch;
  String phone;
  String role;
  String attendanceStatus;
  bool isActive;
  final DateTime joiningDate;

  Employee({
    required this.id,
    required this.name,
    required this.branch,
    required this.phone,
    required this.role,
    required this.attendanceStatus,
    this.isActive = true,
    DateTime? joiningDate,
  }) : joiningDate = DateTime(
          (joiningDate ?? DateTime(2020, 1, 1)).year,
          (joiningDate ?? DateTime(2020, 1, 1)).month,
          (joiningDate ?? DateTime(2020, 1, 1)).day,
        );
}

class EmployeeStore {
  static final ValueNotifier<List<Employee>> employees =
      ValueNotifier<List<Employee>>([
    Employee(
      id: 'EMP001',
      name: 'Rahul Sharma',
      branch: 'Main Branch',
      phone: '9876543210',
      role: 'Cashier',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP002',
      name: 'Priya Patil',
      branch: 'Main Branch',
      phone: '9876543211',
      role: 'Manager',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP003',
      name: 'Amit Shah',
      branch: 'Main Branch',
      phone: '9876543212',
      role: 'Chef',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP004',
      name: 'Neha Joshi',
      branch: 'Main Branch',
      phone: '9876543213',
      role: 'Cashier',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP005',
      name: 'Karan Mehta',
      branch: 'Main Branch',
      phone: '9876543214',
      role: 'Kitchen Staff',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP006',
      name: 'Riya Desai',
      branch: 'Main Branch',
      phone: '9876543215',
      role: 'Waiter',
      attendanceStatus: 'Absent',
    ),
    Employee(
      id: 'EMP007',
      name: 'Sneha Kulkarni',
      branch: 'Andheri Branch',
      phone: '9876543216',
      role: 'Cashier',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP008',
      name: 'Arjun Rao',
      branch: 'Andheri Branch',
      phone: '9876543217',
      role: 'Manager',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP009',
      name: 'Pooja Nair',
      branch: 'Andheri Branch',
      phone: '9876543218',
      role: 'Chef',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP010',
      name: 'Vikas More',
      branch: 'Andheri Branch',
      phone: '9876543219',
      role: 'Kitchen Staff',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP011',
      name: 'Meera Shah',
      branch: 'Andheri Branch',
      phone: '9876543220',
      role: 'Waiter',
      attendanceStatus: 'Absent',
    ),
    Employee(
      id: 'EMP012',
      name: 'Sahil Khan',
      branch: 'Bandra Branch',
      phone: '9876543221',
      role: 'Cashier',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP013',
      name: 'Ananya Rao',
      branch: 'Bandra Branch',
      phone: '9876543222',
      role: 'Manager',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP014',
      name: 'Rohan Patil',
      branch: 'Bandra Branch',
      phone: '9876543223',
      role: 'Chef',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP015',
      name: 'Isha Mehta',
      branch: 'Bandra Branch',
      phone: '9876543224',
      role: 'Cashier',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP016',
      name: 'Dev Joshi',
      branch: 'Bandra Branch',
      phone: '9876543225',
      role: 'Kitchen Staff',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP017',
      name: 'Aarav Shah',
      branch: 'Bandra Branch',
      phone: '9876543226',
      role: 'Waiter',
      attendanceStatus: 'Absent',
    ),
    Employee(
      id: 'EMP018',
      name: 'Kavya Nair',
      branch: 'Powai Branch',
      phone: '9876543227',
      role: 'Cashier',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP019',
      name: 'Aditya Desai',
      branch: 'Powai Branch',
      phone: '9876543228',
      role: 'Manager',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP020',
      name: 'Simran Kaur',
      branch: 'Powai Branch',
      phone: '9876543229',
      role: 'Chef',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP021',
      name: 'Omkar More',
      branch: 'Powai Branch',
      phone: '9876543230',
      role: 'Kitchen Staff',
      attendanceStatus: 'Present',
    ),
    Employee(
      id: 'EMP022',
      name: 'Tara Shah',
      branch: 'Powai Branch',
      phone: '9876543231',
      role: 'Waiter',
      attendanceStatus: 'Absent',
    ),
  ]);

  static int _nextEmployeeNumber = 23;

  static void notifyChanged() {
    employees.value = List<Employee>.from(employees.value);
  }

  static void addEmployee({
    required String name,
    required String phone,
    required String role,
    required String branch,
    DateTime? joiningDate,
  }) {
    final date = joiningDate ?? DateTime.now();

    final employee = Employee(
      id: 'EMP${_nextEmployeeNumber.toString().padLeft(3, '0')}',
      name: name,
      phone: phone,
      role: role,
      branch: branch,
      attendanceStatus: 'Not Marked',
      joiningDate: date,
    );

    _nextEmployeeNumber++;

    employees.value = [...employees.value, employee];
  }

  static void updateAttendance(String employeeId, String status) {
    final employee = employees.value.firstWhere(
      (employee) => employee.id == employeeId,
    );

    employee.attendanceStatus = status;
    notifyChanged();
  }

  static void updateEmployeeName(String employeeId, String name) {
    final employee = employees.value.firstWhere(
      (employee) => employee.id == employeeId,
    );

    employee.name = name;
    notifyChanged();
  }

  static void updateEmployeeStatus(String employeeId, bool isActive) {
    final employee = employees.value.firstWhere(
      (employee) => employee.id == employeeId,
    );

    employee.isActive = isActive;
    notifyChanged();
  }
}
