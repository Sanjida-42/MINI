enum DueStatus { overdue, dueSoon, ok, none }

/// Classifies a due date relative to [now].
/// - null -> none
/// - before today -> overdue
/// - within [soonDays] -> dueSoon
/// - otherwise -> ok
DueStatus dueStatusFor(DateTime? due, {required DateTime now, int soonDays = 7}) {
  if (due == null) return DueStatus.none;
  final today = DateTime(now.year, now.month, now.day);
  final dueDay = DateTime(due.year, due.month, due.day);
  if (dueDay.isBefore(today)) return DueStatus.overdue;
  if (dueDay.difference(today).inDays <= soonDays) return DueStatus.dueSoon;
  return DueStatus.ok;
}
