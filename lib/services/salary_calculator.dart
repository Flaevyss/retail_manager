/// Salary calculation service implementing the EXACT business logic:
/// 
/// Base Salary: 3,000₽ per 12-hour shift (guaranteed)
/// 
/// Revenue Bonus Percentage depends on:
/// 1. Number of employees on shift (1 = solo, 2+ = team)
/// 2. Revenue plan achievement (planIdeal, planMini)
/// 
/// Solo (1 employee):
///   - revenue >= planIdeal: 2.5%
///   - revenue >= planMini OR revenue < planMini: 2.0% (always)
/// 
/// Team (2+ employees):
///   - revenue >= planIdeal: 2.5%
///   - revenue >= planMini: 2.0%
///   - revenue < planMini: 1.5%
/// 
/// Formula: shift_salary = base_salary + (revenue × bonus_percentage)
class SalaryCalculator {
  // static const double _baseSalaryDefault = 3000;
  static const double _bonusSoloDefault = 0.02;
  static const double _bonusSoloIdeal = 0.025;
  static const double _bonusTeamIdeal = 0.025;
  static const double _bonusTeamMini = 0.02;
  static const double _bonusTeamBelow = 0.015;

  /// Calculates the total salary for a single shift
  static double calculateShiftSalary({
    required double baseSalary,
    required double revenue,
    required double planMini,
    required double planIdeal,
    required int employeesCount,
  }) {
    final bonusPercentage = _calculateBonusPercentage(
      revenue: revenue,
      planMini: planMini,
      planIdeal: planIdeal,
      employeesCount: employeesCount,
    );
    
    final revenueBonus = revenue * bonusPercentage;
    return baseSalary + revenueBonus;
  }

  /// Returns the bonus percentage based on shift configuration
  static double _calculateBonusPercentage({
    required double revenue,
    required double planMini,
    required double planIdeal,
    required int employeesCount,
  }) {
    // Handle edge cases for null/zero plans
    final safePlanMini = planMini > 0 ? planMini : 0;
    final safePlanIdeal = planIdeal > 0 ? planIdeal : safePlanMini;

    if (employeesCount == 1) {
      // SOLO SHIFT LOGIC
      if (revenue >= safePlanIdeal && safePlanIdeal > 0) {
        return _bonusSoloIdeal; // 2.5%
      }
      // For solo: always 2.0% regardless of whether mini plan is met
      return _bonusSoloDefault; // 2.0%
    } else {
      // TEAM SHIFT LOGIC (2+ employees)
      if (revenue >= safePlanIdeal && safePlanIdeal > 0) {
        return _bonusTeamIdeal; // 2.5%
      } else if (revenue >= safePlanMini && safePlanMini > 0) {
        return _bonusTeamMini; // 2.0%
      } else {
        // Team failed to meet even mini plan
        return _bonusTeamBelow; // 1.5%
      }
    }
  }

  /// Calculates detailed breakdown for display purposes
  static SalaryBreakdown calculateBreakdown({
    required double baseSalary,
    required double revenue,
    required double planMini,
    required double planIdeal,
    required int employeesCount,
  }) {
    final bonusPercentage = _calculateBonusPercentage(
      revenue: revenue,
      planMini: planMini,
      planIdeal: planIdeal,
      employeesCount: employeesCount,
    );
    
    final revenueBonus = revenue * bonusPercentage;
    final total = baseSalary + revenueBonus;
    
    return SalaryBreakdown(
      baseSalary: baseSalary,
      revenue: revenue,
      bonusPercentage: bonusPercentage,
      revenueBonus: revenueBonus,
      totalSalary: total,
      employeesCount: employeesCount,
    );
  }

  /// Calculates monthly total from a list of shift breakdowns
  static double calculateMonthlyTotal(Iterable<SalaryBreakdown> shifts) {
    return shifts.fold(0, (sum, shift) => sum + shift.totalSalary);
  }
}

/// Immutable result object for salary calculation breakdown
class SalaryBreakdown {
  final double baseSalary;
  final double revenue;
  final double bonusPercentage;
  final double revenueBonus;
  final double totalSalary;
  final int employeesCount;

  const SalaryBreakdown({
    required this.baseSalary,
    required this.revenue,
    required this.bonusPercentage,
    required this.revenueBonus,
    required this.totalSalary,
    required this.employeesCount,
  });

  String get bonusPercentageDisplay => '${(bonusPercentage * 100).toStringAsFixed(1)}%';
  
  String get employeesLabel => employeesCount == 1 ? '1 сотрудник' : '$employeesCount сотрудника';
}