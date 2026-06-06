import 'package:cloud_firestore/cloud_firestore.dart';

class ScheduleModel {
  final String id;
  final String userId;
  final String branchId;
  final DateTime date;
  final String startTime;
  final String endTime;
  final int hours;
  final int employeesCount;
  final double baseSalary;
  final double revenueBonus;
  final double totalSalary;

  const ScheduleModel({
    required this.id,
    required this.userId,
    required this.branchId,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.hours,
    required this.employeesCount,
    required this.baseSalary,
    required this.revenueBonus,
    required this.totalSalary,
  });

  factory ScheduleModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final dateData = data['date'] as Timestamp?;
    return ScheduleModel(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      branchId: data['branchId'] as String? ?? '',
      date: dateData?.toDate() ?? DateTime.now(),
      startTime: data['startTime'] as String? ?? '09:00',
      endTime: data['endTime'] as String? ?? '21:00',
      hours: data['hours'] as int? ?? 12,
      employeesCount: data['employeesCount'] as int? ?? 1,
      baseSalary: (data['baseSalary'] as num?)?.toDouble() ?? 3000,
      revenueBonus: (data['revenueBonus'] as num?)?.toDouble() ?? 0,
      totalSalary: (data['totalSalary'] as num?)?.toDouble() ?? 3000,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'branchId': branchId,
      'date': Timestamp.fromDate(date),
      'startTime': startTime,
      'endTime': endTime,
      'hours': hours,
      'employeesCount': employeesCount,
      'baseSalary': baseSalary,
      'revenueBonus': revenueBonus,
      'totalSalary': totalSalary,
    };
  }

  ScheduleModel copyWith({
    String? id,
    String? userId,
    String? branchId,
    DateTime? date,
    String? startTime,
    String? endTime,
    int? hours,
    int? employeesCount,
    double? baseSalary,
    double? revenueBonus,
    double? totalSalary,
  }) {
    return ScheduleModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      branchId: branchId ?? this.branchId,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      hours: hours ?? this.hours,
      employeesCount: employeesCount ?? this.employeesCount,
      baseSalary: baseSalary ?? this.baseSalary,
      revenueBonus: revenueBonus ?? this.revenueBonus,
      totalSalary: totalSalary ?? this.totalSalary,
    );
  }
}