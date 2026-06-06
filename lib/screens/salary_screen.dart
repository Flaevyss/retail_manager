import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/salary_provider.dart';
import '../models/schedule_model.dart'; // ✅ Added missing import
import '../services/salary_calculator.dart';
import '../widgets/custom_app_bar.dart';
import '../widgets/loading_indicator.dart';

class SalaryScreen extends ConsumerWidget {
  const SalaryScreen({super.key});

  String _formatCurrency(double amount) {
    return NumberFormat.currency(locale: 'ru_RU', symbol: '₽', decimalDigits: 0)
        .format(amount);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    if (authState is! AuthStateAuthenticated) {
      return const Scaffold(body: Center(child: LoadingIndicator()));
    }

    final currentMonth = DateTime.now().copyWith(day: 1);

    final monthlyTotalAsync = ref.watch(monthlySalaryProvider(currentMonth));
    final achievementAsync =
        ref.watch(monthlyAchievementProvider(currentMonth));

    return Scaffold(
      // ✅ Removed const
      appBar: const CustomAppBar(title: 'Salary'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'Monthly Balance',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                    const SizedBox(height: 8),
                    monthlyTotalAsync.when(
                      loading: () => const LoadingIndicator(),
                      error: (err, _) => Text(
                        'Error: $err',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error),
                      ),
                      data: (total) => Text(
                        _formatCurrency(total),
                        style:
                            Theme.of(context).textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Plan Achievement',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        achievementAsync.when(
                          loading: () => const SizedBox.shrink(),
                          error: (_, __) => const SizedBox.shrink(),
                          data: (percent) => Text(
                            '${percent.toStringAsFixed(1)}%',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    achievementAsync.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (_, __) => const LinearProgressIndicator(),
                      data: (percent) => LinearProgressIndicator(
                        value: percent / 100,
                        backgroundColor: Colors.grey[300],
                        color: _getAchievementColor(percent),
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('0₽',
                            style: TextStyle(
                                color: Colors.grey[600], fontSize: 12)),
                        Text('100% Plan',
                            style: TextStyle(
                                color: Colors.grey[600], fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Shift History',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  DateFormat('MMMM yyyy').format(currentMonth),
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 12),
            monthlyTotalAsync.when(
              loading: () => const Center(child: LoadingIndicator()),
              error: (err, stack) => Center(
                child: Text('Error: $err',
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
              data: (_) => _buildShiftsList(context, ref, currentMonth),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShiftsList(BuildContext context, WidgetRef ref, DateTime month) {
    final authState = ref.watch(authProvider);
    if (authState is! AuthStateAuthenticated) return const SizedBox.shrink();

    final schedulesAsync = ref.watch(schedulesForDayProvider(DateTime.now()));

    return schedulesAsync.when(
      loading: () => const Center(child: LoadingIndicator()),
      error: (err, _) => Center(
        child: Text('Error: $err',
            style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ),
      data: (schedules) {
        if (schedules.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(Icons.receipt_long, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No shifts this month',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: schedules.length,
          itemBuilder: (context, index) {
            final schedule = schedules[index];
            return _buildShiftDetailCard(context, ref, schedule);
          },
        );
      },
    );
  }

  Widget _buildShiftDetailCard(
      BuildContext context, WidgetRef ref, ScheduleModel schedule) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat('EEE, MMM d').format(schedule.date),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                Text(
                  '${schedule.startTime} - ${schedule.endTime}',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primary
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    '${schedule.hours}ч • ${schedule.employeesCount == 1 ? '1 сотрудник' : '${schedule.employeesCount} сотрудника'}',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<SalaryBreakdown>(
              future: ref.read(salaryBreakdownProvider(schedule).future),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                }

                if (snapshot.hasError || !snapshot.hasData) {
                  return Text(
                    'Error calculating details',
                    style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 13),
                  );
                }

                final breakdown = snapshot.data!;

                return Column(
                  children: [
                    _buildBreakdownRow(
                        context, 'База', _formatCurrency(breakdown.baseSalary)),
                    if (breakdown.revenueBonus > 0) ...[
                      _buildBreakdownRow(
                        context,
                        'Бонус',
                        '${_formatCurrency(breakdown.revenueBonus)} (${breakdown.bonusPercentageDisplay} от ${_formatCurrency(breakdown.revenue)})',
                        isBonus: true,
                      ),
                    ],
                    const Divider(height: 24),
                    _buildBreakdownRow(
                      context,
                      'Итого',
                      _formatCurrency(breakdown.totalSalary),
                      isTotal: true,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBreakdownRow(BuildContext context, String label, String value,
      {bool isBonus = false, bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: isBonus
                  ? Colors.amber[800]
                  : (isTotal ? null : Colors.grey[700]),
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              fontSize: isTotal ? 15 : 14,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: isTotal ? Theme.of(context).colorScheme.primary : null,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              fontSize: isTotal ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }

  Color _getAchievementColor(double percent) {
    if (percent >= 100) return Colors.green;
    if (percent >= 75) return Colors.blue;
    if (percent >= 50) return Colors.orange;
    return Colors.red;
  }
}
