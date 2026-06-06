import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/schedule_model.dart';
import '../models/revenue_model.dart';
// import '../services/firestore_service.dart';
import '../services/salary_calculator.dart';
import 'auth_provider.dart';

// Provider for fetching schedules for a specific day
final schedulesForDayProvider = StreamProvider.family<List<ScheduleModel>, DateTime>((ref, day) {
  final authState = ref.watch(authProvider);
  final firestoreService = ref.watch(firestoreServiceProvider);
  
  if (authState is! AuthStateAuthenticated) {
    return Stream.value([]);
  }
  
  return firestoreService.getSchedulesForDayStream(authState.user.uid, day);
});

// Provider for fetching revenue for a specific branch and date
final revenueForDateProvider = StreamProvider.family<RevenueModel?, DateTime>((ref, date) {
  final authState = ref.watch(authProvider);
  final firestoreService = ref.watch(firestoreServiceProvider);
  
  if (authState is! AuthStateAuthenticated || authState.user.branchId.isEmpty) {
    return Stream.value(null);
  }
  
  return firestoreService.getRevenueForBranchAndDateStream(
    authState.user.branchId, 
    date,
  );
});

// Provider that combines schedule + revenue to calculate salary breakdown
final salaryBreakdownProvider = FutureProvider.family<SalaryBreakdown, ScheduleModel>((ref, schedule) async {
  final firestoreService = ref.watch(firestoreServiceProvider);
  
  // Fetch revenue for the same date and branch
  final revenue = await firestoreService
      .getRevenueForBranchAndDateStream(schedule.branchId, schedule.date)
      .first;
  
  if (revenue == null) {
    // Return breakdown with zero bonus if no revenue data
    return SalaryBreakdown(
      baseSalary: schedule.baseSalary,
      revenue: 0,
      bonusPercentage: 0,
      revenueBonus: 0,
      totalSalary: schedule.baseSalary,
      employeesCount: schedule.employeesCount,
    );
  }
  
  return SalaryCalculator.calculateBreakdown(
    baseSalary: schedule.baseSalary,
    revenue: revenue.actual,
    planMini: revenue.planMini,
    planIdeal: revenue.planIdeal,
    employeesCount: schedule.employeesCount,
  );
});

// Provider for monthly salary calculation
final monthlySalaryProvider = FutureProvider.family<double, DateTime>((ref, monthStart) async {
  final authState = ref.watch(authProvider);
  final firestoreService = ref.watch(firestoreServiceProvider);
  
  if (authState is! AuthStateAuthenticated) return 0;
  
  final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 0, 23, 59, 59);
  
  // Fetch all schedules for the month
  final schedules = await firestoreService
      .getSchedulesForUserStream(authState.user.uid, monthStart, monthEnd)
      .first;
  
  double total = 0;
  
  for (final schedule in schedules) {
    final revenue = await firestoreService
        .getRevenueForBranchAndDateStream(schedule.branchId, schedule.date)
        .first;
    
    if (revenue != null) {
      final salary = SalaryCalculator.calculateShiftSalary(
        baseSalary: schedule.baseSalary,
        revenue: revenue.actual,
        planMini: revenue.planMini,
        planIdeal: revenue.planIdeal,
        employeesCount: schedule.employeesCount,
      );
      total += salary;
    } else {
      // No revenue data: only base salary
      total += schedule.baseSalary;
    }
  }
  
  return total;
});

// Provider for monthly plan achievement percentage
final monthlyAchievementProvider = StreamProvider.family<double, DateTime>((ref, monthStart) async* {
  final authState = ref.watch(authProvider);
  final firestoreService = ref.watch(firestoreServiceProvider);
  
  if (authState is! AuthStateAuthenticated || authState.user.branchId.isEmpty) {
    yield 0;
    return;
  }
  
  final monthEnd = DateTime(monthStart.year, monthStart.month + 1, 0, 23, 59, 59);
  
  await for (final revenues in firestoreService.getRevenueForBranchStream(
    authState.user.branchId,
    monthStart,
    monthEnd,
  )) {
    if (revenues.isEmpty) {
      yield 0;
      continue;
    }
    
    final totalActual = revenues.fold(0.0, (sum, r) => sum + r.actual);
    final totalIdeal = revenues.fold(0.0, (sum, r) => sum + r.planIdeal);
    
    if (totalIdeal == 0) {
      yield 0;
    } else {
      yield (totalActual / totalIdeal * 100).clamp(0, 100);
    }
  }
});