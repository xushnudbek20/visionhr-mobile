import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';

/// Dam olish so'rovi (backend: day_off_requests).
class DayOffRequest {
  DayOffRequest({
    required this.id,
    required this.date,
    required this.status,
    required this.statusLabel,
    this.note,
    this.reviewerName,
    this.reviewSource,
    this.userName,
    this.positionName,
  });

  final int id;
  final DateTime date;
  final String status; // pending | approved | rejected | cancelled
  final String statusLabel;
  final String? note;
  final String? reviewerName;
  final String? reviewSource;
  final String? userName;
  final String? positionName;

  bool get isPending => status == 'pending';

  factory DayOffRequest.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final position = user is Map ? user['position'] : null;
    return DayOffRequest(
      id: json['id'] as int,
      date: DateTime.parse('${json['date']}'.substring(0, 10)),
      status: '${json['status']}',
      statusLabel: '${json['status_label'] ?? json['status']}',
      note: json['note'] as String?,
      reviewerName: json['reviewer_name'] as String?,
      reviewSource: json['review_source'] as String?,
      userName: user is Map ? user['name'] as String? : null,
      positionName: position is Map ? position['name'] as String? : null,
    );
  }
}

class DayOffRepository {
  DayOffRepository(this._dio);
  final Dio _dio;

  /// Backend bilan bir xil: kamida 2 kun oldin.
  static const minAdvanceDays = 2;

  Future<List<DayOffRequest>> mine() async {
    final res = await _dio.get('/hr/my/day-off-requests');
    return (res.data['data'] as List)
        .map((e) => DayOffRequest.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> create(DateTime date, String? note) async {
    final d = '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    await _dio.post('/hr/my/day-off-requests', data: {
      'date': d,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    });
  }

  Future<void> cancel(int id) =>
      _dio.post('/hr/my/day-off-requests/$id/cancel');

  Future<List<DayOffRequest>> pendingForReview() async {
    final res = await _dio.get('/hr/day-off-requests',
        queryParameters: {'status': 'pending', 'per_page': 200});
    return (res.data['data']['data'] as List)
        .map((e) => DayOffRequest.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> review(int id, {required bool approve}) =>
      _dio.post('/hr/day-off-requests/$id/${approve ? 'approve' : 'reject'}');
}

final dayOffRepositoryProvider = Provider(
    (ref) => DayOffRepository(ref.watch(dioProvider)));

final myDayOffRequestsProvider = FutureProvider.autoDispose(
    (ref) => ref.watch(dayOffRepositoryProvider).mine());

final reviewDayOffRequestsProvider = FutureProvider.autoDispose(
    (ref) => ref.watch(dayOffRepositoryProvider).pendingForReview());
