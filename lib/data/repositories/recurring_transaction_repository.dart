import 'package:isar/isar.dart';
import 'package:uuid/uuid.dart';
import '../models/expense_entry.dart';
import '../models/income_entry.dart';
import '../models/recurring_transaction.dart';

class RecurringTransactionRepository {
  RecurringTransactionRepository(this._isar);

  final Isar _isar;
  final _uuid = const Uuid();

  Stream<List<RecurringTransaction>> watchAllRecurring() {
    return _isar.recurringTransactions
        .where()
        .sortByStartAtDesc()
        .watch(fireImmediately: true);
  }

  Future<void> saveRecurring(RecurringTransaction recurring) async {
    await _isar.writeTxn(() async {
      await _isar.recurringTransactions.put(recurring);
    });
  }

  Future<void> updateRecurring(RecurringTransaction recurring) async {
    await _isar.writeTxn(() async {
      await _isar.recurringTransactions.put(recurring);
    });
  }

  Future<void> setActive(String uuid, bool isActive) async {
    await _isar.writeTxn(() async {
      final rule = await _isar.recurringTransactions
          .filter()
          .uuidEqualTo(uuid)
          .findFirst();
      if (rule != null) {
        rule.isActive = isActive;
        await _isar.recurringTransactions.put(rule);
      }
    });
  }

  Future<void> deleteRecurring(String uuid) async {
    await _isar.writeTxn(() async {
      final rule = await _isar.recurringTransactions
          .filter()
          .uuidEqualTo(uuid)
          .findFirst();
      if (rule != null) {
        await _isar.recurringTransactions.delete(rule.id);
      }
    });
  }

  Future<void> materializeDueEntries({DateTime? now}) async {
    final current = now ?? DateTime.now();
    final recurring = await _isar.recurringTransactions
        .filter()
        .isActiveEqualTo(true)
        .findAll();

    if (recurring.isEmpty) return;

    await _isar.writeTxn(() async {
      for (final rule in recurring) {
        if (rule.isCompleted) {
          rule.isActive = false;
          await _isar.recurringTransactions.put(rule);
          continue;
        }

        final occurrences = dueOccurrences(rule, current);
        if (occurrences.isEmpty) continue;

        final total = rule.instalmentCount;
        final paidBefore = rule.paidInstalments;
        String titleFor(int i) => total == null
            ? rule.title
            : instalmentTitle(rule.title, paidBefore + i + 1, total);

        if (rule.type == RecurringTransactionType.income.index) {
          final entries = [
            for (var i = 0; i < occurrences.length; i++)
              IncomeEntry()
                ..uuid = _uuid.v4()
                ..amount = rule.amount
                ..source = titleFor(i)
                ..category = rule.category
                ..fundUuid = rule.fundUuid
                ..loggedAt = occurrences[i],
          ];
          await _isar.incomeEntrys.putAll(entries);
        } else {
          final entries = [
            for (var i = 0; i < occurrences.length; i++)
              ExpenseEntry()
                ..uuid = _uuid.v4()
                ..amount = rule.amount
                ..purpose = titleFor(i)
                ..category = rule.category
                ..fundUuid = rule.fundUuid
                ..loggedAt = occurrences[i],
          ];
          await _isar.expenseEntrys.putAll(entries);
        }

        rule.lastGeneratedAt = occurrences.last;
        if (total != null) {
          rule.instalmentsPaid = paidBefore + occurrences.length;
          if (rule.isCompleted) rule.isActive = false;
        }
        await _isar.recurringTransactions.put(rule);
      }
    });
  }
}

/// When [rule] next logs an entry, ignoring whether that is already due.
/// Null once a fixed-length plan has logged every instalment.
DateTime? nextScheduledOccurrence(RecurringTransaction rule) {
  if (rule.isCompleted) return null;
  return rule.lastGeneratedAt == null
      ? rule.startAt
      : _addFrequency(rule.lastGeneratedAt!, rule.frequency);
}

enum RecurringSortOption {
  nextDueSoonest('Next Due: Soonest First'),
  nextDueLatest('Next Due: Latest First'),
  valueHighToLow('Value: High to Low'),
  valueLowToHigh('Value: Low to High');

  const RecurringSortOption(this.label);
  final String label;
}

/// [rules] ordered by [option], as a new list.
///
/// Sorting by next due date keeps active rules first, then paused ones, then
/// completed plans (which have no next date). Ties keep their original order.
List<RecurringTransaction> sortRecurring(
  List<RecurringTransaction> rules,
  RecurringSortOption option,
) {
  int group(RecurringTransaction r) => r.isCompleted ? 2 : (r.isActive ? 0 : 1);

  int compare(RecurringTransaction a, RecurringTransaction b) {
    switch (option) {
      case RecurringSortOption.valueHighToLow:
        return b.amount.compareTo(a.amount);
      case RecurringSortOption.valueLowToHigh:
        return a.amount.compareTo(b.amount);
      case RecurringSortOption.nextDueSoonest:
      case RecurringSortOption.nextDueLatest:
        final byGroup = group(a).compareTo(group(b));
        if (byGroup != 0) return byGroup;
        final aNext = nextScheduledOccurrence(a);
        final bNext = nextScheduledOccurrence(b);
        if (aNext == null || bNext == null) return 0;
        return option == RecurringSortOption.nextDueSoonest
            ? aNext.compareTo(bNext)
            : bNext.compareTo(aNext);
    }
  }

  // List.sort is not stable, so break ties on the original position.
  final indexed = rules.indexed.toList()
    ..sort((a, b) {
      final c = compare(a.$2, b.$2);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final (_, rule) in indexed) rule];
}

/// Occurrences of [rule] that are due by [now] and not yet logged. A rule with
/// a fixed number of instalments never yields more than it still owes.
List<DateTime> dueOccurrences(RecurringTransaction rule, DateTime now) {
  final occurrences = <DateTime>[];
  if (!rule.isActive) return occurrences;

  final total = rule.instalmentCount;
  final remaining = total == null ? null : total - rule.paidInstalments;
  if (remaining != null && remaining <= 0) return occurrences;

  var next = rule.lastGeneratedAt == null
      ? rule.startAt
      : _addFrequency(rule.lastGeneratedAt!, rule.frequency);

  while (!next.isAfter(now)) {
    if (remaining != null && occurrences.length >= remaining) break;
    occurrences.add(next);
    next = _addFrequency(next, rule.frequency);
  }

  return occurrences;
}

DateTime _addFrequency(DateTime from, int frequencyCode) {
  final frequency = _frequencyFromCode(frequencyCode);
  switch (frequency) {
    case RecurrenceFrequency.daily:
      return from.add(const Duration(days: 1));
    case RecurrenceFrequency.weekly:
      return from.add(const Duration(days: 7));
    case RecurrenceFrequency.monthly:
      return _addMonths(from, 1);
    case RecurrenceFrequency.yearly:
      return _addMonths(from, 12);
  }
}

RecurrenceFrequency _frequencyFromCode(int code) {
  if (code < 0 || code >= RecurrenceFrequency.values.length) {
    return RecurrenceFrequency.monthly;
  }
  return RecurrenceFrequency.values[code];
}

DateTime _addMonths(DateTime date, int months) {
  final monthIndex = date.month - 1 + months;
  final targetYear = date.year + (monthIndex ~/ 12);
  final targetMonth = (monthIndex % 12) + 1;
  final lastDayOfMonth = DateTime(targetYear, targetMonth + 1, 0).day;
  final targetDay = date.day <= lastDayOfMonth ? date.day : lastDayOfMonth;

  return DateTime(
    targetYear,
    targetMonth,
    targetDay,
    date.hour,
    date.minute,
    date.second,
    date.millisecond,
    date.microsecond,
  );
}
