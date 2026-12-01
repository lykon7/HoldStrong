import 'package:flutter_test/flutter_test.dart';
import 'package:holdstrong/data/backup/backup_service.dart';
import 'package:holdstrong/data/models/fund_account.dart';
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

  test('recurring csv shows instalment progress and status', () {
    final fund = FundAccount()
      ..uuid = 'f1'
      ..name = 'Card, Visa'
      ..openingBalance = 0
      ..createdAt = DateTime(2026, 1, 1);
    final bnpl = _monthlyRule(
        firstLogged: first, instalmentCount: 4, instalmentsPaid: 2)
      ..fundUuid = 'f1';
    final done = _monthlyRule(
        firstLogged: DateTime(2025, 1, 1),
        instalmentCount: 3,
        instalmentsPaid: 3)
      ..uuid = 'done'
      ..isActive = false;
    final salary = _monthlyRule(firstLogged: DateTime(2026, 5, 1))
      ..uuid = 'salary'
      ..type = RecurringTransactionType.income.index
      ..title = 'Salary';

    final csv = BackupService.recurringCsv(
        funds: [fund], rules: [done, bnpl, salary]);
    final lines = csv.replaceFirst('\uFEFF', '').trim().split('\n');

    expect(lines[0],
        'title,type,amount,frequency,account,category,status,'
        'instalments_total,instalments_paid,instalments_left,'
        'start_at,last_logged_at,next_due,uuid');
    // Newest start first; no-end rules leave the instalment columns blank.
    expect(lines[1], startsWith('Salary,income,1000.0,monthly,,,active,,,,'));
    expect(lines[2],
        startsWith('Daraz,expense,1000.0,monthly,"Card, Visa",,active,4,2,2,'));
    expect(lines[2], contains('2026-02-10T00:00:00.000,r'));
    expect(lines[3], startsWith('Daraz,expense,1000.0,monthly,,,completed,3,3,0,'));
    expect(lines[3], endsWith(',,done'));
  });
}
