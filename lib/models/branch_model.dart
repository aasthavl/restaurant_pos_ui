
import 'package:flutter/material.dart';

class BranchModel {
  final String id;
  final String name;
  final String address;
  final String phone;
  final Color color;

  const BranchModel({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.color,
  });
}
