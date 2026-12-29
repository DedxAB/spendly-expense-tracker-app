/// Income allocation for a period: where money went out of the income
/// account. Mirrors Home's available-to-spend formula:
/// `income - expense - investment - goalTransfer`.
class OutflowBreakdown {
  const OutflowBreakdown({
    required this.income,
    required this.expense,
    required this.investment,
    required this.goalTransfer,
    required this.goalContributions,
    required this.goalWithdrawals,
  });

  final double income;
  final double expense;
  final double investment;

  /// Net manual goal transfer for the period (contributions minus withdrawals).
  final double goalTransfer;

  /// Gross manual goal contributions before withdrawals.
  final double goalContributions;

  /// Gross manual goal withdrawals, reported as a positive amount.
  final double goalWithdrawals;

  /// Net amount paid out: expenses + investments + manual goal transfers.
  double get outflow => expense + investment + goalTransfer;

  /// Income not paid out this period (negative means outflow exceeded income).
  double get left => income - outflow;
}

/// Outflow allocation for one trend bucket (a week in monthly view, a month
/// in yearly view).
class OutflowPoint {
  const OutflowPoint({
    required this.date,
    required this.income,
    required this.expense,
    required this.investment,
    required this.goalTransfer,
  });

  final DateTime date;
  final double income;
  final double expense;
  final double investment;
  final double goalTransfer;

  double get outflow => expense + investment + goalTransfer;

  double get left => income - outflow;
}
