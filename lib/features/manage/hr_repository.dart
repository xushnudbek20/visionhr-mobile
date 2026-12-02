import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/features/manage/manage_repository.dart';

/// Boshqaruv rejimi: oyliklar, bonus/jarima, vakansiyalar
/// (web'dagi bilan bir xil `hr/*` endpointlari).

double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

class SalaryRow {
  SalaryRow(Map<String, dynamic> j)
      : id = (j['id'] as num).toInt(),
        userName = '${(j['user'] as Map?)?['name'] ?? '—'}',
        base = _num(j['base_salary']),
        bonus = _num(j['bonus_total']),
        fine = _num(j['fine_total']),
        net = _num(j['net_salary']),
        paid = _num(j['paid_total']),
        remaining = _num(j['remaining']),
        workedDays = (j['worked_days'] as num?)?.toInt() ?? 0,
        totalDays = (j['total_work_days'] as num?)?.toInt() ?? 0,
        paymentStatus = '${j['payment_status'] ?? ''}',
        statusLabel = '${j['status_label'] ?? ''}';

  final int id;
  final String userName, paymentStatus, statusLabel;
  final double base, bonus, fine, net, paid, remaining;
  final int workedDays, totalDays;

  bool get isPaid => remaining <= 0.01 && net > 0;
}

class FineBonusRow {
  FineBonusRow(Map<String, dynamic> j)
      : id = (j['id'] as num).toInt(),
        isBonus = j['type'] == 'bonus',
        amount = _num(j['amount']),
        userName = '${(j['user'] as Map?)?['name'] ?? '—'}',
        category = (j['fine_bonus_type'] as Map?)?['name'] as String?,
        reason = j['reason'] as String?,
        date = DateTime.tryParse('${j['date']}');
  final int id;
  final bool isBonus;
  final double amount;
  final String userName;
  final String? category, reason;
  final DateTime? date;
}

class FineBonusType {
  FineBonusType(Map<String, dynamic> j)
      : id = (j['id'] as num).toInt(),
        name = '${j['name']}',
        defaultAmount = _num(j['default_amount']);
  final int id;
  final String name;
  final double defaultAmount;
}

class VacancyRow {
  VacancyRow(Map<String, dynamic> j)
      : id = (j['id'] as num).toInt(),
        name = '${j['name']}',
        description = j['description'] as String?,
        isActive = j['is_active'] == true || j['is_active'] == 1,
        questions = (j['questions'] as List?)?.length ?? 0;
  final int id;
  final String name;
  final String? description;
  final bool isActive;
  final int questions;
}

class HrRepository {
  HrRepository(this._dio);
  final Dio _dio;

  static List<Map<String, dynamic>> _page(dynamic data) {
    final d = data['data'];
    final list = d is Map ? d['data'] : d;
    return [for (final e in (list as List)) Map<String, dynamic>.from(e)];
  }

  // ---- Oyliklar ----
  Future<List<SalaryRow>> salaries(int year, int month) async {
    final res = await _dio.get('/hr/salaries', queryParameters: {
      'year': year,
      'month': month,
      'auto': 1, // web'dagidek: yo'q bo'lsa hisoblab beradi
      'per_page': 500,
    });
    return [for (final j in _page(res.data)) SalaryRow(j)]
      ..sort((a, b) => a.userName.compareTo(b.userName));
  }

  Future<void> pay(int reportId, double amount, String? comment) =>
      _dio.post('/hr/salaries/$reportId/payments', data: {
        'amount': amount,
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      });

  // ---- Bonus / jarima ----
  Future<List<FineBonusType>> fineBonusTypes() async {
    final res = await _dio.get('/hr/fine-bonus-types');
    return [for (final j in _page(res.data)) FineBonusType(j)];
  }

  Future<FineBonusType> createFineBonusType(String name) async {
    final res =
        await _dio.post('/hr/fine-bonus-types', data: {'name': name.trim()});
    return FineBonusType(Map<String, dynamic>.from(res.data['data']));
  }

  Future<List<FineBonusRow>> recentFineBonuses() async {
    final res =
        await _dio.get('/hr/fine-bonuses', queryParameters: {'per_page': 50});
    return [for (final j in _page(res.data)) FineBonusRow(j)];
  }

  Future<List<IdName>> employees() async {
    final res = await _dio.get('/settings/users', queryParameters: {
      'for_hr': 1,
      'status': 1,
      'per_page': 500,
    });
    return [
      for (final j in _page(res.data))
        IdName((j['id'] as num).toInt(), '${j['name']}')
    ]..sort((a, b) => a.name.compareTo(b.name));
  }

  Future<void> addFineBonus({
    required int userId,
    required int typeId,
    required bool isBonus,
    required double amount,
    required DateTime date,
    String? reason,
  }) =>
      _dio.post('/hr/fine-bonuses', data: {
        'user_id': userId,
        'fine_bonus_type_id': typeId,
        'type': isBonus ? 'bonus' : 'fine',
        'amount': amount,
        'date': ManageRepository.ymd(date),
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      });

  // ---- Vakansiyalar ----
  Future<List<VacancyRow>> vacancies() async {
    final res =
        await _dio.get('/hr/vacancies', queryParameters: {'per_page': 100});
    return [for (final j in _page(res.data)) VacancyRow(j)];
  }

  Future<void> createVacancy({
    required String name,
    String? description,
    required List<String> questions,
    bool isActive = true,
  }) =>
      _dio.post('/hr/vacancies', data: {
        'name': name.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
        'is_active': isActive,
        'questions': [
          for (final q in questions)
            if (q.trim().isNotEmpty) {'text': q.trim(), 'type': 'text'},
        ],
      });

  Future<void> setVacancyActive(int id, bool active) =>
      _dio.put('/hr/vacancies/$id', data: {'is_active': active});
}

final hrRepositoryProvider =
    Provider((ref) => HrRepository(ref.watch(dioProvider)));

final salariesProvider = FutureProvider.autoDispose
    .family<List<SalaryRow>, (int, int)>(
        (ref, ym) => ref.watch(hrRepositoryProvider).salaries(ym.$1, ym.$2));

final fineBonusTypesProvider = FutureProvider.autoDispose(
    (ref) => ref.watch(hrRepositoryProvider).fineBonusTypes());

final recentFineBonusesProvider = FutureProvider.autoDispose(
    (ref) => ref.watch(hrRepositoryProvider).recentFineBonuses());

final employeesProvider = FutureProvider.autoDispose(
    (ref) => ref.watch(hrRepositoryProvider).employees());

final vacanciesProvider = FutureProvider.autoDispose(
    (ref) => ref.watch(hrRepositoryProvider).vacancies());
