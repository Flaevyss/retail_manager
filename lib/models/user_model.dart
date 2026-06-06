import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String email;
  final String firstName;
  final String lastName;
  final String branchId;
  final String branchName;
  final String role; // 'employee' | 'admin'
  final double baseSalary;
  final double balance;

  const UserModel({
    required this.uid,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.branchId,
    required this.branchName,
    required this.role,
    this.baseSalary = 3000,
    this.balance = 0,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] as String? ?? '',
      firstName: data['firstName'] as String? ?? '',
      lastName: data['lastName'] as String? ?? '',
      branchId: data['branchId'] as String? ?? '',
      branchName: data['branchName'] as String? ?? 'No branch assigned',
      role: data['role'] as String? ?? 'employee',
      baseSalary: (data['baseSalary'] as num?)?.toDouble() ?? 3000,
      balance: (data['balance'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'branchId': branchId,
      'branchName': branchName,
      'role': role,
      'baseSalary': baseSalary,
      'balance': balance,
    };
  }

  String get fullName => '$firstName $lastName'.trim();

  UserModel copyWith({
    String? uid,
    String? email,
    String? firstName,
    String? lastName,
    String? branchId,
    String? branchName,
    String? role,
    double? baseSalary,
    double? balance,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      branchId: branchId ?? this.branchId,
      branchName: branchName ?? this.branchName,
      role: role ?? this.role,
      baseSalary: baseSalary ?? this.baseSalary,
      balance: balance ?? this.balance,
    );
  }
}