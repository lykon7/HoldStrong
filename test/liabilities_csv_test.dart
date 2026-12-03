import 'package:flutter_test/flutter_test.dart';
import 'package:holdstrong/data/backup/backup_service.dart';
import 'package:holdstrong/data/models/fund_account.dart';
import 'package:holdstrong/data/models/liability_item.dart';

LiabilityItem _item(String uuid, String title, DateTime due, LiabilityType type) =>
    LiabilityItem()
      ..uuid = uuid
      ..title = title
      ..type = type.index
      ..amount = 2500
      ..dueDate = due
      ..createdAt = DateTime(2026, 1, 1);

void main() {
  test('liabilities csv lists instalments and bills, soonest due first', () {
    final card = FundAccount()
      ..uuid = 'f1'
      ..name = 'Card, Visa'
      ..openingBalance = 0
      ..createdAt = DateTime(2026, 1, 1);
    final bnpl = _item('b2', 'Koko "TV"', DateTime(2026, 12, 20), LiabilityType.bnpl)
      ..instalmentNumber = 2
      ..totalInstalments = 4
      ..groupUuid = 'g1'
      ..linkedFundUuid = 'f1'
      ..isPaid = true;
    final rent = _item('r1', 'Rent', DateTime(2026, 12, 5), LiabilityType.bill)
      ..isRecurring = true
      ..recurrenceFrequency = LiabilityFrequency.monthly.index
      ..notes = 'line1\nline2';

    final csv = BackupService.liabilitiesCsv(funds: [card], liabilities: [bnpl, rent]);
    final lines = csv.replaceFirst('﻿', '').trim().split('\n');

    expect(lines[0],
        'title,type,amount,due_date,status,recurring,frequency,'
        'instalment,instalments_total,account,archived,notes,group_uuid,uuid');
    expect(lines[1], startsWith('Rent,bill,2500.0,2026-12-05T00:00:00.000,unpaid,true,monthly,,,,false,"line1'));
    expect(csv, contains('"Koko ""TV""",bnpl,2500.0,2026-12-20T00:00:00.000,paid,false,,2,4,"Card, Visa",false,,g1,b2'));
  });
}
