import 'package:intl/intl.dart';
import '../../models/member_model.dart';
import '../../models/payment_model.dart';

class RentStatusSummary {
  final int totalStartedCycles;
  final List<int> unpaidCycleIndices;
  final int pendingMonths;
  final double totalPendingAmount;
  final DateTime nextDueDate;
  final DateTime reminderDate; // Always 1 day before nextDueDate
  final bool isReminderDay;
  final bool isDueToday;
  final bool isOverdue;
  final String reminderMessage;

  const RentStatusSummary({
    required this.totalStartedCycles,
    required this.unpaidCycleIndices,
    required this.pendingMonths,
    required this.totalPendingAmount,
    required this.nextDueDate,
    required this.reminderDate,
    required this.isReminderDay,
    required this.isDueToday,
    required this.isOverdue,
    required this.reminderMessage,
  });

  bool get isFullyPaid => pendingMonths == 0;
}

class RentCalculator {
  /// Adds [months] to [date], clamping day to the last day of the target month
  /// (e.g., Jan 31 + 1 month -> Feb 28/29).
  static DateTime addMonthsClamped(DateTime date, int months) {
    final totalMonths = (date.year * 12 + (date.month - 1)) + months;
    final targetYear = totalMonths ~/ 12;
    final targetMonth = (totalMonths % 12) + 1;
    final lastDayOfTargetMonth = DateTime(targetYear, targetMonth + 1, 0).day;
    final clampedDay =
        date.day > lastDayOfTargetMonth ? lastDayOfTargetMonth : date.day;
    return DateTime(targetYear, targetMonth, clampedDay);
  }

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Computes the label for a 1-based [cycleIndex] starting from [joinDate].
  static String cycleLabelFor(DateTime joinDate, int cycleIndex) {
    final start = addMonthsClamped(dateOnly(joinDate), cycleIndex - 1);
    return DateFormat('MMM yyyy (dd MMM)').format(start);
  }

  /// Calculates dynamic rent status, multi-month pending dues, and
  /// 1-day-before + due-day reminder triggers for [member].
  static RentStatusSummary evaluate({
    required Member member,
    required List<RentPayment> memberPayments,
    DateTime? referenceDate,
  }) {
    final now = dateOnly(referenceDate ?? DateTime.now());
    final join = dateOnly(member.joinDate);

    if (member.monthlyRent <= 0) {
      final nextCycle = addMonthsClamped(join, 1);
      return RentStatusSummary(
        totalStartedCycles: 0,
        unpaidCycleIndices: const [],
        pendingMonths: 0,
        totalPendingAmount: 0,
        nextDueDate: nextCycle,
        reminderDate: nextCycle.subtract(const Duration(days: 1)),
        isReminderDay: false,
        isDueToday: false,
        isOverdue: false,
        reminderMessage: 'Monthly rent will be assigned by Owner.',
      );
    }

    // Count how many monthly cycles have started since joinDate up to `now`
    int startedCycles = 0;
    while (!addMonthsClamped(join, startedCycles).isAfter(now)) {
      startedCycles++;
    }
    if (startedCycles == 0) {
      startedCycles = 1; // At least 1st cycle if joinDate is today/future
    }

    final paidIndices = memberPayments.map((p) => p.cycleIndex).toSet();
    final unpaid = <int>[];
    for (int i = 1; i <= startedCycles; i++) {
      if (!paidIndices.contains(i)) {
        unpaid.add(i);
      }
    }

    final pendingMonths = unpaid.length + member.manualPendingMonths;
    final totalPending = (unpaid.length * member.monthlyRent) +
        (member.manualPendingAmount > 0
            ? member.manualPendingAmount
            : member.manualPendingMonths * member.monthlyRent);

    // Next due date:
    // - If unpaid cycles exist, it's the start date of the earliest unpaid cycle
    // - If all paid, it's the upcoming cycle start date
    final nextCycleIndex = unpaid.isNotEmpty ? unpaid.first : startedCycles + 1;
    final nextDueDate = addMonthsClamped(join, nextCycleIndex - 1);
    final reminderDate = nextDueDate.subtract(const Duration(days: 1));

    final isReminderDay = isSameDay(now, reminderDate);
    final isDueToday = isSameDay(now, nextDueDate);
    final isOverdue = pendingMonths > 0 && now.isAfter(nextDueDate);

    final formattedDue = DateFormat('dd MMM yyyy').format(nextDueDate);
    String message;
    if (isOverdue) {
      message =
          'Overdue: $pendingMonths month(s) rent pending (₹${totalPending.toStringAsFixed(0)}). Due was $formattedDue.';
    } else if (isDueToday && pendingMonths > 0) {
      message =
          'Rent Due Today ($formattedDue): Please pay ₹${member.monthlyRent.toStringAsFixed(0)} now.';
    } else if (isReminderDay) {
      message =
          'Reminder: Your rent of ₹${member.monthlyRent.toStringAsFixed(0)} is due tomorrow ($formattedDue).';
    } else if (pendingMonths > 0) {
      message =
          'Pending: $pendingMonths month(s) due (₹${totalPending.toStringAsFixed(0)}).';
    } else {
      message =
          'All clear! Next rent due on $formattedDue (Reminder on ${DateFormat('dd MMM').format(reminderDate)}).';
    }

    return RentStatusSummary(
      totalStartedCycles: startedCycles,
      unpaidCycleIndices: unpaid,
      pendingMonths: pendingMonths,
      totalPendingAmount: totalPending,
      nextDueDate: nextDueDate,
      reminderDate: reminderDate,
      isReminderDay: isReminderDay,
      isDueToday: isDueToday,
      isOverdue: isOverdue,
      reminderMessage: message,
    );
  }
}
