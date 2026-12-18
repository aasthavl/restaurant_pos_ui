
import 'package:flutter/material.dart';

import '../models/branch_model.dart';
import 'audit_log_store.dart';

class BranchStore {
  BranchStore._();

  static final ValueNotifier<List<BranchModel>> branches =
      ValueNotifier<List<BranchModel>>([
    const BranchModel(
      id: 'main_branch',
      name: 'Main Branch',
      address: 'Mumbai',
      phone: '+91 98765 43210',
      color: Color(0xFF263A35),
    ),
    const BranchModel(
      id: 'andheri_branch',
      name: 'Andheri Branch',
      address: 'Andheri, Mumbai',
      phone: '+91 98765 43211',
      color: Color(0xFFD58B60),
    ),
    const BranchModel(
      id: 'bandra_branch',
      name: 'Bandra Branch',
      address: 'Bandra, Mumbai',
      phone: '+91 98765 43212',
      color: Color(0xFF789080),
    ),
    const BranchModel(
      id: 'powai_branch',
      name: 'Powai Branch',
      address: 'Powai, Mumbai',
      phone: '+91 98765 43213',
      color: Color(0xFF8B7868),
    ),
  ]);

  static void addBranch(BranchModel branch) {
    branches.value = [
      ...branches.value,
      branch,
    ];

    AuditLogStore.record(
      action: 'Branch Added',
      entity: 'Branch',
      entityId: branch.id,
      oldValue: 'Branch did not exist',
      newValue:
          'Name: ${branch.name}, '
          'Address: ${branch.address}, '
          'Phone: ${branch.phone}',
    );
  }

  static void updateBranch(BranchModel updatedBranch) {
    BranchModel? oldBranch;

    for (final branch in branches.value) {
      if (branch.id == updatedBranch.id) {
        oldBranch = branch;
        break;
      }
    }

    // Do not update or log if the branch does not exist.
    if (oldBranch == null) return;

    final hasChanges =
        oldBranch.name != updatedBranch.name ||
        oldBranch.address != updatedBranch.address ||
        oldBranch.phone != updatedBranch.phone ||
        oldBranch.color != updatedBranch.color;

    branches.value = branches.value.map((branch) {
      if (branch.id == updatedBranch.id) {
        return updatedBranch;
      }
      return branch;
    }).toList();

    if (hasChanges) {
      AuditLogStore.record(
        action: 'Branch Updated',
        entity: 'Branch',
        entityId: updatedBranch.id,
        oldValue:
            'Name: ${oldBranch.name}, '
            'Address: ${oldBranch.address}, '
            'Phone: ${oldBranch.phone}',
        newValue:
            'Name: ${updatedBranch.name}, '
            'Address: ${updatedBranch.address}, '
            'Phone: ${updatedBranch.phone}',
      );
    }
  }
}
