
import 'package:flutter/foundation.dart';

import '../services/audit_log_store.dart';

// ======================================================
// EMPLOYEE MODEL
// ======================================================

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

// ======================================================
// SHARED ATTENDANCE RECORD
// ======================================================

class AttendanceRecord {
  String status;
  DateTime? inTime;
  DateTime? outTime;
  bool missingOut;

  AttendanceRecord({
    required this.status,
    this.inTime,
    this.outTime,
    this.missingOut = false,
  });
}

// ======================================================
// EMPLOYEE STORE
// ======================================================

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

  // ====================================================
  // ATTENDANCE STORAGE
  // ====================================================

  static final Map<String, AttendanceRecord> _attendanceRecords = {};

  static final ValueNotifier<int> attendanceRevision =
      ValueNotifier<int>(0);

  static String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  static String _recordKey(String employeeId, DateTime date) {
    return '$employeeId-${_dateKey(date)}';
  }

  static String _formatAuditTime(DateTime? time) {
    if (time == null) return 'Not recorded';

    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  static void _notifyAttendanceChanged() {
    attendanceRevision.value++;
  }

  static void notifyChanged() {
    employees.value = List<Employee>.from(employees.value);
  }

  // ====================================================
  // SAMPLE ATTENDANCE INITIALIZATION
  // ====================================================

  static void initializeSampleAttendance({
    required Iterable<Employee> branchEmployees,
    required DateTime date,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDate = DateTime(date.year, date.month, date.day);

    if (selectedDate != today) return;

    int sampleIndex = 0;
    bool changed = false;

    for (final employee in branchEmployees) {
      final key = _recordKey(employee.id, selectedDate);

      if (_attendanceRecords.containsKey(key)) {
        sampleIndex++;
        continue;
      }

      if (employee.attendanceStatus == 'Present') {
        final sampleTime = DateTime(
          selectedDate.year,
          selectedDate.month,
          selectedDate.day,
          9,
          sampleIndex * 5,
        );

        _attendanceRecords[key] = AttendanceRecord(
          status: 'Present',
          inTime: sampleTime,
        );
      } else {
        _attendanceRecords[key] = AttendanceRecord(
          status: employee.attendanceStatus,
        );
      }

      sampleIndex++;
      changed = true;
    }

    if (changed) {
      _notifyAttendanceChanged();
    }
  }

  // ====================================================
  // GET ATTENDANCE RECORD
  // ====================================================

  static AttendanceRecord getAttendanceRecord(
    Employee employee,
    DateTime date,
  ) {
    final key = _recordKey(employee.id, date);

    if (_attendanceRecords.containsKey(key)) {
      return _attendanceRecords[key]!;
    }

    final now = DateTime.now();

    final isToday = date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;

    final record = AttendanceRecord(
      status: isToday ? employee.attendanceStatus : 'Not Marked',
    );

    _attendanceRecords[key] = record;

    return record;
  }

  static List<AttendanceRecord> getAttendanceRecords(
    Employee employee,
    DateTime date,
  ) {
    final record = getAttendanceRecord(employee, date);
    return [record];
  }

  // ====================================================
  // MARK PRESENT
  // ====================================================

  static void markPresent(
    String employeeId,
    DateTime date,
    DateTime inTime,
  ) {
    final employee = employees.value.firstWhere(
      (e) => e.id == employeeId,
    );

    final key = _recordKey(employeeId, date);
    final oldRecord = _attendanceRecords[key];

    final oldValue = oldRecord == null
        ? 'No attendance record'
        : 'Status: ${oldRecord.status}, IN: ${_formatAuditTime(oldRecord.inTime)}, OUT: ${_formatAuditTime(oldRecord.outTime)}';

    _attendanceRecords[key] = AttendanceRecord(
      status: 'Present',
      inTime: inTime,
    );

    final now = DateTime.now();

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      employee.attendanceStatus = 'Present';
      notifyChanged();
    }

    _notifyAttendanceChanged();

    AuditLogStore.record(
      action: 'Employee Marked Present',
      entity: 'Attendance',
      entityId: employee.id,
      oldValue: oldValue,
      newValue:
          'Employee: ${employee.name}, Branch: ${employee.branch}, Status: Present, IN: ${_formatAuditTime(inTime)}',
    );
  }

  // ====================================================
  // MARK ABSENT
  // ====================================================

  static void markAbsent(String employeeId, DateTime date) {
    final employee = employees.value.firstWhere(
      (e) => e.id == employeeId,
    );

    final key = _recordKey(employeeId, date);
    final oldRecord = _attendanceRecords[key];

    final oldValue = oldRecord == null
        ? 'No attendance record'
        : 'Status: ${oldRecord.status}, IN: ${_formatAuditTime(oldRecord.inTime)}, OUT: ${_formatAuditTime(oldRecord.outTime)}';

    _attendanceRecords[key] = AttendanceRecord(
      status: 'Absent',
    );

    final now = DateTime.now();

    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      employee.attendanceStatus = 'Absent';
      notifyChanged();
    }

    _notifyAttendanceChanged();

    AuditLogStore.record(
      action: 'Employee Marked Absent',
      entity: 'Attendance',
      entityId: employee.id,
      oldValue: oldValue,
      newValue:
          'Employee: ${employee.name}, Branch: ${employee.branch}, Status: Absent',
    );
  }

  // ====================================================
  // ADD OR CORRECT OUT TIME
  // ====================================================

  static void updateOutTime(
    String employeeId,
    DateTime date,
    DateTime? outTime,
  ) {
    final employee = employees.value.firstWhere(
      (e) => e.id == employeeId,
    );

    final record = getAttendanceRecord(employee, date);
    final oldOutTime = record.outTime;

    record.outTime = outTime;
    record.missingOut = false;
    record.status = 'Present';

    _notifyAttendanceChanged();

    if (oldOutTime != outTime) {
      AuditLogStore.record(
        action: oldOutTime == null
            ? 'Attendance OUT Time Added'
            : 'Attendance OUT Time Corrected',
        entity: 'Attendance',
        entityId: employee.id,
        oldValue: 'OUT: ${_formatAuditTime(oldOutTime)}',
        newValue:
            'Employee: ${employee.name}, Branch: ${employee.branch}, OUT: ${_formatAuditTime(outTime)}',
      );
    }
  }

  // ====================================================
  // UPDATE ATTENDANCE STATUS
  // ====================================================

  static void updateAttendance(String employeeId, String status) {
    final employee = employees.value.firstWhere(
      (e) => e.id == employeeId,
    );

    final oldStatus = employee.attendanceStatus;

    employee.attendanceStatus = status;

    final now = DateTime.now();
    final record = getAttendanceRecord(employee, now);

    final oldRecordStatus = record.status;

    record.status = status;

    if (status == 'Absent' || status == 'Not Marked') {
      record.inTime = null;
      record.outTime = null;
      record.missingOut = false;
    }

    notifyChanged();
    _notifyAttendanceChanged();

    if (oldStatus != status || oldRecordStatus != status) {
      AuditLogStore.record(
        action: 'Attendance Status Updated',
        entity: 'Attendance',
        entityId: employee.id,
        oldValue: oldStatus,
        newValue:
            'Employee: ${employee.name}, Branch: ${employee.branch}, Status: $status',
      );
    }
  }

  // ====================================================
  // UPDATE EMPLOYEE NAME
  // ====================================================

  static void updateEmployeeName(
    String employeeId,
    String newName,
  ) {
    final employee = employees.value.firstWhere(
      (e) => e.id == employeeId,
    );

    final oldName = employee.name;

    if (oldName == newName) return;

    employee.name = newName;
    notifyChanged();

    AuditLogStore.record(
      action: 'Employee Renamed',
      entity: 'Employee',
      entityId: employee.id,
      oldValue: oldName,
      newValue: newName,
    );
  }

  // ====================================================
  // ACTIVATE / DEACTIVATE EMPLOYEE
  // ====================================================

  static void updateEmployeeStatus(
    String employeeId,
    bool isActive,
  ) {
    final employee = employees.value.firstWhere(
      (e) => e.id == employeeId,
    );

    final oldStatus = employee.isActive;

    if (oldStatus == isActive) return;

    employee.isActive = isActive;
    notifyChanged();

    AuditLogStore.record(
      action: isActive
          ? 'Employee Activated'
          : 'Employee Deactivated',
      entity: 'Employee',
      entityId: employee.id,
      oldValue: oldStatus ? 'Active' : 'Inactive',
      newValue:
          '${isActive ? 'Active' : 'Inactive'} - ${employee.name}, ${employee.branch}',
    );
  }

  // ====================================================
  // ADD EMPLOYEE
  // ====================================================

  static void addEmployee({
    required String name,
    required String branch,
    required String phone,
    required String role,
    required DateTime joiningDate,
  }) {
    final id =
        'EMP${_nextEmployeeNumber.toString().padLeft(3, '0')}';

    _nextEmployeeNumber++;

    final employee = Employee(
      id: id,
      name: name,
      branch: branch,
      phone: phone,
      role: role,
      attendanceStatus: 'Not Marked',
      joiningDate: joiningDate,
    );

    employees.value = [
      ...employees.value,
      employee,
    ];

    AuditLogStore.record(
      action: 'Employee Added',
      entity: 'Employee',
      entityId: employee.id,
      oldValue: 'Employee did not exist',
      newValue:
          'Name: ${employee.name}, Branch: ${employee.branch}, Role: ${employee.role}, Phone: ${employee.phone}',
    );
  }
}
