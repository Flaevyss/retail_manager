import 'package:cloud_firestore/cloud_firestore.dart';

class RevenueModel {
  final String id;
  final String branchId;
  final DateTime date;
  final double actual;
  final double planMini;
  final double planIdeal;

  const RevenueModel({
    required this.id,
    required this.branchId,
    required this.date,
    required this.actual,
    required this.planMini,
    required this.planIdeal,
  });

  factory RevenueModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final dateData = data['date'] as Timestamp?;
    return RevenueModel(
      id: doc.id,
      branchId: data['branchId'] as String? ?? '',
      date: dateData?.toDate() ?? DateTime.now(),
      actual: (data['actual'] as num?)?.toDouble() ?? 0,
      planMini: (data['planMini'] as num?)?.toDouble() ?? 0,
      planIdeal: (data['planIdeal'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'branchId': branchId,
      'date': Timestamp.fromDate(date),
      'actual': actual,
      'planMini': planMini,
      'planIdeal': planIdeal,
    };
  }

  double get achievementPercent {
    if (planIdeal == 0) return 0;
    return (actual / planIdeal * 100).clamp(0, 100);
  }

  RevenueModel copyWith({
    String? id,
    String? branchId,
    DateTime? date,
    double? actual,
    double? planMini,
    double? planIdeal,
  }) {
    return RevenueModel(
      id: id ?? this.id,
      branchId: branchId ?? this.branchId,
      date: date ?? this.date,
      actual: actual ?? this.actual,
      planMini: planMini ?? this.planMini,
      planIdeal: planIdeal ?? this.planIdeal,
    );
  }
}