import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';

/// Boshqaruv rejimi (direktor / HR): backend `hr/manage/*`.

enum StaffState { working, left, absent }

class StaffEvent {
  StaffEvent(Map<String, dynamic> j)
      : type = '${j['type']}',
        time = DateTime.tryParse('${j['time']}')?.toLocal(),
        location = j['location'] as String?;
  final String type; // in | out
  final DateTime? time;
  final String? location;
}

class StaffRow {
  StaffRow(Map<String, dynamic> j)
      : id = j['id'] as int,
        name = '${j['name']}',
        phone = j['phone'] as String?,
        position = j['position'] as String?,
        locations = [for (final l in (j['locations'] as List? ?? [])) '$l'],
        state = switch (j['state']) {
          'working' => StaffState.working,
          'left' => StaffState.left,
          _ => StaffState.absent,
        },
        firstIn = DateTime.tryParse('${j['first_in']}')?.toLocal(),
        lastOut = DateTime.tryParse('${j['last_out']}')?.toLocal(),
        location = j['location'] as String?,
        isLate = j['is_late'] == true,
        lateMinutes = (j['late_minutes'] as num?)?.toInt() ?? 0,
        events = [
          for (final e in (j['events'] as List? ?? []))
            StaffEvent(Map<String, dynamic>.from(e)),
        ];

  final int id;
  final String name;
  final String? phone, position, location;
  final List<String> locations;
  final StaffState state;
  final DateTime? firstIn, lastOut;
  final bool isLate;
  final int lateMinutes;
  final List<StaffEvent> events;
}

class StaffDay {
  StaffDay(Map<String, dynamic> j)
      : summary = Map<String, dynamic>.from(j['summary'] as Map),
        employees = [
          for (final e in (j['employees'] as List))
            StaffRow(Map<String, dynamic>.from(e)),
        ];
  final Map<String, dynamic> summary;
  final List<StaffRow> employees;

  int count(String key) => (summary[key] as num?)?.toInt() ?? 0;
}

class IdName {
  IdName(this.id, this.name);
  final int id;
  final String name;
}

class EmployeeFormOptions {
  EmployeeFormOptions(Map<String, dynamic> j)
      : locations = _list(j['locations'], (m) => '${m['name']}'),
        positions = _list(j['positions'], (m) => '${m['name']}'),
        schedules = _list(j['schedules'], (m) {
          final start = '${m['start_time'] ?? ''}';
          final end = '${m['end_time'] ?? ''}';
          final name = m['name'] ?? m['title'];
          final time = start.length >= 5 && end.length >= 5
              ? '${start.substring(0, 5)}–${end.substring(0, 5)}'
              : '';
          return [if (name != null) '$name', if (time.isNotEmpty) time]
              .join(' · ')
              .ifEmpty('Jadval #${m['id']}');
        });

  final List<IdName> locations, positions, schedules;

  static List<IdName> _list(
          dynamic raw, String Function(Map<String, dynamic>) label) =>
      [
        for (final e in (raw as List? ?? []))
          IdName((e['id'] as num).toInt(), label(Map<String, dynamic>.from(e))),
      ];
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

class ManageRepository {
  ManageRepository(this._dio);
  final Dio _dio;

  static String ymd(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<StaffDay> day(DateTime date) async {
    final res = await _dio
        .get('/hr/manage/today', queryParameters: {'date': ymd(date)});
    return StaffDay(Map<String, dynamic>.from(res.data['data']));
  }

  Future<EmployeeFormOptions> options() async {
    final res = await _dio.get('/hr/manage/options');
    return EmployeeFormOptions(Map<String, dynamic>.from(res.data['data']));
  }

  Future<void> addEmployee({
    required String name,
    required String phone,
    required String login,
    required String password,
    List<int> locationIds = const [],
    int? scheduleId,
    int? positionId,
  }) =>
      _dio.post('/hr/manage/employees', data: {
        'name': name,
        'phone': phone,
        'login': login,
        'password': password,
        'location_ids': locationIds,
        if (scheduleId != null) 'employee_schedule_id': scheduleId,
        if (positionId != null) 'position_id': positionId,
      });
}

final manageRepositoryProvider =
    Provider((ref) => ManageRepository(ref.watch(dioProvider)));

final staffDayProvider = FutureProvider.autoDispose.family<StaffDay, DateTime>(
    (ref, date) => ref.watch(manageRepositoryProvider).day(date));

final employeeFormOptionsProvider = FutureProvider.autoDispose(
    (ref) => ref.watch(manageRepositoryProvider).options());
