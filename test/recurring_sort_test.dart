import 'package:flutter_test/flutter_test.dart';
import 'package:holdstrong/data/models/recurring_transaction.dart';
import 'package:holdstrong/data/repositories/recurring_transaction_repository.dart';

RecurringTransaction _rule(
  String uuid, {
  required double amount,
  required DateTime lastLogged,
  bool isActive = true,
  int? instalmentCount,
  int? instalmentsPaid,
}) {
  return RecurringTransaction()
    ..uuid = uuid
    ..type = RecurringTransactionType.expense.index
    ..amount = amount
    ..title = uuid
    ..startAt = lastLogged
    ..lastGeneratedAt = lastLogged
    ..frequency = RecurrenceFrequency.monthly.index
    ..isActive = isActive
    ..instalmentCount = instalmentCount
    ..instalmentsPaid = instalmentsPaid;
}

List<String> _ids(List<RecurringTransaction> rules) =>
    [for (final r in rules) r.uuid];

void main() {
  final rules = [
    _rule('late', amount: 500, lastLogged: DateTime(2026, 3, 20)),
    _rule('done',
        amount: 900,
        lastLogged: DateTime(2026, 1, 1),
        instalmentCount: 3,
        instalmentsPaid: 3),
    _rule('paused',
        amount: 100, lastLogged: DateTime(2026, 1, 5), isActive: false),
    _rule('soon', amount: 2000, lastLogged: DateTime(2026, 3, 1)),
  ];

  test('next due soonest puts active first, then paused, then completed', () {
    expect(_ids(sortRecurring(rules, RecurringSortOption.nextDueSoonest)),
        ['soon', 'late', 'paused', 'done']);
  });

  test('next due latest reverses dates but keeps the groups', () {
    expect(_ids(sortRecurring(rules, RecurringSortOption.nextDueLatest)),
        ['late', 'soon', 'paused', 'done']);
  });

  test('value sorts by amount in both directions', () {
    expect(_ids(sortRecurring(rules, RecurringSortOption.valueHighToLow)),
        ['soon', 'done', 'late', 'paused']);
    expect(_ids(sortRecurring(rules, RecurringSortOption.valueLowToHigh)),
        ['paused', 'late', 'done', 'soon']);
  });

  test('does not modify the input list', () {
    final before = _ids(rules);
    sortRecurring(rules, RecurringSortOption.valueHighToLow);
    expect(_ids(rules), before);
  });
}
