import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_mobile/features/manage/fine_bonus_screen.dart';
import 'package:hr_mobile/features/manage/hr_repository.dart';
import 'package:hr_mobile/features/manage/manage_repository.dart';
import 'package:hr_mobile/features/manage/salaries_screen.dart';
import 'package:hr_mobile/features/manage/vacancies_screen.dart';

class _FakeHr extends HrRepository {
  _FakeHr() : super(Dio());
  final calls = <String, dynamic>{};

  @override
  Future<List<SalaryRow>> salaries(int year, int month) async => [
        SalaryRow({
          'id': 7,
          'user': {'name': 'Aziz Karimov'},
          'base_salary': 5000000,
          'bonus_total': 200000,
          'fine_total': 50000,
          'net_salary': 5150000,
          'paid_total': 1000000,
          'remaining': 4150000,
          'worked_days': 20,
          'total_work_days': 22,
        }),
      ];

  @override
  Future<void> pay(int reportId, double amount, String? comment) async =>
      calls['pay'] = (reportId, amount);

  @override
  Future<List<FineBonusRow>> recentFineBonuses() async => [];

  @override
  Future<List<IdName>> employees() async => [IdName(3, 'Ziyoda Rahimova')];

  @override
  Future<List<FineBonusType>> fineBonusTypes() async => [
        FineBonusType({'id': 4, 'name': 'KPI', 'default_amount': 300000})
      ];

  @override
  Future<void> addFineBonus({
    required int userId,
    required int typeId,
    required bool isBonus,
    required double amount,
    required DateTime date,
    String? reason,
  }) async =>
      calls['fb'] = (userId, typeId, isBonus, amount);

  @override
  Future<List<VacancyRow>> vacancies() async => [];

  @override
  Future<void> createVacancy({
    required String name,
    String? description,
    required List<String> questions,
    bool isActive = true,
  }) async =>
      calls['vac'] = (name, questions.length);
}

Future<_FakeHr> _pump(WidgetTester t, Widget home) async {
  final repo = _FakeHr();
  await t.pumpWidget(ProviderScope(
    overrides: [hrRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(home: home),
  ));
  await t.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('oylik berish: qoldiq summasi bilan to‘lov yuboriladi',
      (t) async {
    final repo = await _pump(t, const SalariesScreen());
    expect(find.text('Aziz Karimov'), findsOneWidget);
    await t.tap(find.text('Aziz Karimov'));
    await t.pumpAndSettle();
    await t.tap(find.text('Oylik berish'));
    await t.pumpAndSettle();
    expect(repo.calls['pay'], (7, 4150000.0));
  });

  testWidgets('bonus qo‘shish: toifadan summa olinadi', (t) async {
    final repo = await _pump(t, const AddFineBonusScreen());
    await t.tap(find.text('Xodim'));
    await t.pumpAndSettle();
    await t.tap(find.text('Ziyoda Rahimova').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Toifa'));
    await t.pumpAndSettle();
    await t.tap(find.text('KPI').last);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Bonusni saqlash'), 200,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Bonusni saqlash'));
    await t.pumpAndSettle();
    expect(repo.calls['fb'], (3, 4, true, 300000.0));
  });

  testWidgets('vakansiya yaratish: standart savollar bilan', (t) async {
    final repo = await _pump(t, const AddVacancyScreen());
    await t.enterText(
        find.widgetWithText(TextFormField, 'Lavozim nomi'), 'Kassir');
    await t.scrollUntilVisible(find.text('Vakansiyani e’lon qilish'), 200,
        scrollable: find.byType(Scrollable).first);
    await t.drag(find.byType(ListView), const Offset(0, -300));
    await t.pumpAndSettle();
    await t.tap(find.text('Vakansiyani e’lon qilish'));
    await t.pumpAndSettle();
    expect(repo.calls['vac'], ('Kassir', 4));
  });
}
