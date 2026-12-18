
import 'package:flutter/foundation.dart';

class AuditLogEntry {
  final String actor;
  final String role;
  final String? branchId;
  final String action;
  final String entity;
  final String entityId;
  final String oldValue;
  final String newValue;
  final DateTime timestamp;

  const AuditLogEntry({
    required this.actor,
    required this.role,
    this.branchId,
    required this.action,
    required this.entity,
    required this.entityId,
    required this.oldValue,
    required this.newValue,
    required this.timestamp,
  });
}

class AuditLogStore {
  AuditLogStore._();

  static final AuditLogStore instance = AuditLogStore._();

  static final ValueNotifier<List<AuditLogEntry>> logs =
      ValueNotifier<List<AuditLogEntry>>([]);

  static String currentUsername = 'Unknown';
  static String currentRole = 'Unknown';
  static String? currentBranchId;

  static void setCurrentActor({
    required String username,
    required String role,
    String? branchId,
  }) {
    currentUsername = username;
    currentRole = role;
    currentBranchId = branchId;
  }

  static void record({
    required String action,
    required String entity,
    required String entityId,
    String oldValue = 'N/A',
    String newValue = 'N/A',
  }) {
    final entry = AuditLogEntry(
      actor: currentUsername,
      role: currentRole,
      branchId: currentBranchId,
      action: action,
      entity: entity,
      entityId: entityId,
      oldValue: oldValue,
      newValue: newValue,
      timestamp: DateTime.now(),
    );

    logs.value = [entry, ...logs.value];
  }

  static void clearForTesting() {
    logs.value = [];
  }
}
