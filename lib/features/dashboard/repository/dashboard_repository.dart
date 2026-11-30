import 'dart:convert';

import 'package:dio/dio.dart';
import '../models/inout_model.dart';

class DashboardRepository {
  final Dio _dio;

  DashboardRepository(this._dio);

  Future<Map<String, dynamic>> getUserDetails(int userId) async {
    final response =
        await _dio.get('/settings/users/$userId', queryParameters: {
      'relations': 'locations|todayWorkDay|location|warehouse|employeeSchedule',
    });
    return Map<String, dynamic>.from(response.data['data']);
  }

  Future<List<InOutModel>> getAttendanceLogs({
    required int userId,
    required String fromDate,
    required String toDate,
  }) async {
    final logs = <InOutModel>[];
    var page = 1;
    while (true) {
      final response = await _dio.get('/hr/in-outs', queryParameters: {
        'user_id': userId,
        'from_date': fromDate,
        'to_date': toDate,
        'page': page,
        'per_page': 100,
      });
      final data = response.data['data'];
      final rows = (data is Map ? data['data'] : data) as List;
      logs.addAll(rows
          .map((row) => InOutModel.fromJson(Map<String, dynamic>.from(row))));
      if (data is! Map || page >= (int.tryParse('${data['last_page']}') ?? 1)) {
        break;
      }
      page++;
    }
    return logs;
  }

  Future<void> submitAttendance({
    required String type,
    required int locationId,
    required String photoBase64,
    String? comment,
  }) async {
    await _dio.post(
      '/hr/in-outs',
      data: FormData.fromMap({
        'type': type,
        'location_id': locationId.toString(),
        'photo': MultipartFile.fromBytes(base64Decode(photoBase64),
            filename: 'photo.jpg', contentType: DioMediaType('image', 'jpeg')),
        if (comment != null) 'comment': comment,
      }),
      options: Options(
        contentType: 'multipart/form-data',
        sendTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
  }
}
