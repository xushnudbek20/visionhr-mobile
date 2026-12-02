import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_mobile/features/finance/my_salary.dart';

final _report = SalaryReportView({
  'month': 11,
  'status_label': 'Tasdiqlangan',
  'payment_status': 'partial',
  'base_salary': '5000000.00',
  'bonus_total': 350000,
  'kpi_total': 300000,
  'fine_total': 20000,
  'off_days_amount': 0,
  'net_salary': 5330000,
  'paid_total': 2000000,
  'remaining': 3330000,
  'worked_days': 22,
  'total_work_days': 24,
  'bonus_items': [
    {
      'date': '2026-11-10',
      'reason': 'Reja bajarildi',
      'fine_bonus_type_name': 'KPI',
      'amount': 300000
    },
  ],
  'fine_items': [
    {'date': '2026-11-03', 'reason': 'Kechikish', 'amount': 20000},
  ],
});

void main() {
  test('money formats with spaces', () {
    expect(money(5330000), '5 330 000 so‘m');
    expect(money(0), '0 so‘m');
  });

  testWidgets('Shows totals, KPI line and items', (tester) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        mySalaryProvider.overrideWith((ref, year) async => [_report]),
      ],
      child: const MaterialApp(home: MySalaryScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Noyabr'), findsOneWidget);
    expect(find.text('KPI'), findsWidgets);
    expect(find.text('+ 300 000 so‘m'), findsWidgets);
    expect(find.text('Qisman to‘langan'), findsOneWidget);
    expect(find.text('Reja bajarildi'), findsOneWidget);
    expect(find.text('Kechikish'), findsOneWidget);
  });
}
