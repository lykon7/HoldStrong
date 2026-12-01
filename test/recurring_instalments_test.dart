import 'package:flutter_test/flutter_test.dart';
import 'package:holdstrong/data/models/recurring_transaction.dart';
import 'package:holdstrong/data/repositories/recurring_transaction_repository.dart';

RecurringTransaction _monthlyRule({
  required DateTime firstLogged,
  int? instalmentCount,
  int? instalmentsPaid,
}) {
  return RecurringTransaction()
    ..uuid = 'r'
    ..type = RecurringTransactionType.expense.index
    ..amount = 1000
    ..title = 'Daraz'
    ..startAt = firstLogged
    ..lastGeneratedAt = firstLogged
    ..frequency = RecurrenceFrequency.monthly.index
    ..instalmentCount = instalmentCount
    ..instalmentsPaid = instalmentsPaid;
}

void main() {
  final first = DateTime(2026, 1, 10);
  final muchLater = DateTime(2027, 1, 1);

  test('a rule without instalments keeps repeating', () {
    final rule = _monthlyRule(firstLogged: first);
    expect(dueOccurrences(rule, muchLater), hasLength(11));
  });

  test('a 1-of-4 plan yields only the 3 remaining instalments', () {
    final rule =
        _monthlyRule(firstLogged: first, instalmentCount: 4, instalmentsPaid: 1);
    expect(dueOccurrences(rule, muchLater), [
      DateTime(2026, 2, 10),
      DateTime(2026, 3, 10),
      DateTime(2026, 4, 10),
    ]);
  });

  test('only instalments already due are yielded', () {
    final rule =
        _monthlyRule(firstLogged: first, instalmentCount: 6, instalmentsPaid: 1);
    expect(dueOccurrences(rule, DateTime(2026, 3, 15)), hasLength(2));
  });

  test('a fully paid plan is completed and yields nothing', () {
    final rule =
        _monthlyRule(firstLogged: first, instalmentCount: 3, instalmentsPaid: 3);
    expect(rule.isCompleted, isTrue);
    expect(dueOccurrences(rule, muchLater), isEmpty);
  });

  test('instalment titles show position in the plan', () {
    expect(instalmentTitle('Daraz', 2, 4), 'Daraz (2/4)');
  });
}
