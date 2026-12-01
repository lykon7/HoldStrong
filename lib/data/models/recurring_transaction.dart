import 'package:isar/isar.dart';

part 'recurring_transaction.g.dart';

enum RecurringTransactionType { income, expense }

extension RecurringTransactionTypeLabel on RecurringTransactionType {
  String get label {
    switch (this) {
      case RecurringTransactionType.income:
        return 'Income';
      case RecurringTransactionType.expense:
        return 'Expense';
    }
  }
}

enum RecurrenceFrequency { daily, weekly, monthly, yearly }

extension RecurrenceFrequencyLabel on RecurrenceFrequency {
  String get label {
    switch (this) {
      case RecurrenceFrequency.daily:
        return 'Daily';
      case RecurrenceFrequency.weekly:
        return 'Weekly';
      case RecurrenceFrequency.monthly:
        return 'Monthly';
      case RecurrenceFrequency.yearly:
        return 'Yearly';
    }
  }
}

@collection
class RecurringTransaction {
  Id id = Isar.autoIncrement;

  @Index(unique: true)
  late String uuid;

  late int type;
  late double amount;
  late String title;
  String? category;

  @Index()
  String? fundUuid;

  @Index()
  late DateTime startAt;

  DateTime? lastGeneratedAt;

  late int frequency;

  bool isActive = true;

  /// Total instalments in a fixed-length plan (e.g. buy-now-pay-later split
  /// into 3, 4 or 6). Null means the rule repeats forever.
  int? instalmentCount;

  /// Instalments logged so far, including the first one logged when the rule
  /// was created. Only meaningful when [instalmentCount] is set.
  int? instalmentsPaid;
}

extension RecurringInstalments on RecurringTransaction {
  bool get hasInstalments => instalmentCount != null;

  int get paidInstalments => instalmentsPaid ?? 0;

  /// True once every instalment of a fixed-length plan has been logged.
  bool get isCompleted =>
      instalmentCount != null && paidInstalments >= instalmentCount!;
}

/// Title for the [number]th of [total] instalments, e.g. "Daraz (2/4)".
String instalmentTitle(String title, int number, int total) =>
    '$title ($number/$total)';

