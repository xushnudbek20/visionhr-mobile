import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_mobile/features/dashboard/models/inout_model.dart';
import 'package:hr_mobile/features/dashboard/presentation/monthly_report_screen.dart';
import 'package:hr_mobile/features/dashboard/repository/dashboard_repository.dart';

void main() {
  test('Attendance uploads the photo as a JPEG file', () async {
    final dio = Dio();
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      final form = request.data as FormData;
      expect(request.contentType, 'multipart/form-data');
      expect(Map.fromEntries(form.fields), {'type': 'in', 'location_id': '4'});
      expect(form.files.single.key, 'photo');
      expect(form.files.single.value.contentType.toString(), 'image/jpeg');
      expect(form.files.single.value.length, 3);
      handler.resolve(Response(requestOptions: request, statusCode: 201));
    }));
    await DashboardRepository(dio)
        .submitAttendance(type: 'in', locationId: 4, photoBase64: '/9j/');
  });
  test('Leap day, repeated visits and an exit-only day group by local date',
      () {
    final month = AttendanceMonth(DateTime(2024, 2), [
      InOutModel(type: 'in', createdAt: '2024-02-29T13:00:00'),
      InOutModel(type: 'out', createdAt: '2024-02-28T17:00:00'),
      InOutModel(type: 'in', createdAt: '2024-02-29T09:00:00'),
      InOutModel(type: 'out', createdAt: '2024-02-29T12:00:00'),
      InOutModel(type: 'in', createdAt: '2024-03-01T09:00:00'),
    ]);
    expect(month.attended, 1);
    expect(month.total, 4);
    expect(month.days[29]!.map((event) => event.type), ['in', 'out', 'in']);
  });
  test('Every attendance page requests the same employee and month', () async {
    final dio = Dio();
    final pages = <int>[];
    dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
      expect(request.path, '/hr/in-outs');
      final query = request.queryParameters;
      expect(query['user_id'], 7);
      expect(query['from_date'], '2026-11-01');
      expect(query['to_date'], '2026-11-30');
      pages.add(query['page'] as int);
      handler.resolve(Response(requestOptions: request, data: {
        'data': {
          'last_page': 2,
          'data': [
            {
              'id': pages.last,
              'type': 'in',
              'created_at': '2026-11-01T08:00:00'
            }
          ]
        }
      }));
    }));
    final logs = await DashboardRepository(dio).getAttendanceLogs(
        userId: 7, fromDate: '2026-11-01', toDate: '2026-11-30');
    expect(pages, [1, 2]);
    expect(logs.map((log) => log.id), [1, 2]);
  });
}
