import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_mobile/features/auth/models/user_model.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/features/auth/repository/auth_repository.dart';
import 'package:hr_mobile/features/day_off/day_off_repository.dart';
import 'package:hr_mobile/features/day_off/day_off_screen.dart';

class _FakeAuth extends AuthNotifier {
  _FakeAuth(UserModel user)
      : super(AuthRepository(Dio()), const FlutterSecureStorage()) {
    state = AuthState(
        isCheckingToken: false, isAuthenticated: true, user: user);
  }

  @override
  Future<void> checkToken() async {}
}

class _FakeRepo extends DayOffRepository {
  _FakeRepo() : super(Dio());
  final reviewed = <String>[];

  @override
  Future<List<DayOffRequest>> mine() async => [
        DayOffRequest.fromJson({
          'id': 1,
          'date': '2026-12-10',
          'status': 'pending',
          'status_label': 'Kutilmoqda',
          'note': 'To‘y',
        }),
        DayOffRequest.fromJson({
          'id': 2,
          'date': '2026-11-20',
          'status': 'approved',
          'status_label': 'Tasdiqlangan',
          'reviewer_name': 'Saeed',
        }),
      ];

  @override
  Future<List<DayOffRequest>> pendingForReview() async => [
        DayOffRequest.fromJson({
          'id': 7,
          'date': '2026-12-12',
          'status': 'pending',
          'status_label': 'Kutilmoqda',
          'user': {
            'name': 'Barotova Madina',
            'position': {'name': 'Kassir'}
          },
        }),
      ];

  @override
  Future<void> review(int id, {required bool approve}) async =>
      reviewed.add('$id:${approve ? 'approve' : 'reject'}');
}

Widget _app(UserModel user, _FakeRepo repo) => ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => _FakeAuth(user)),
        dayOffRepositoryProvider.overrideWithValue(repo),
      ],
      child: const MaterialApp(home: DayOffScreen()),
    );

void main() {
  test('UserModel reads the review flag', () {
    expect(
        UserModel.fromJson({
          'id': 1,
          'name': 'A',
          'can_review_day_off_requests': true
        }).canReviewDayOffRequests,
        isTrue);
    expect(UserModel.fromJson({'id': 1, 'name': 'A'}).canReviewDayOffRequests,
        isFalse);
  });

  testWidgets('Employee sees own requests and no review tab', (tester) async {
    await tester.pumpWidget(_app(UserModel(id: 1, name: 'Xodim'), _FakeRepo()));
    await tester.pumpAndSettle();

    expect(find.text('Dam olish so‘rash'), findsOneWidget);
    expect(find.text('Kutilmoqda'), findsOneWidget);
    expect(find.text('Tasdiqlangan'), findsOneWidget);
    expect(find.byTooltip('Bekor qilish'), findsOneWidget); // faqat kutilayotganda
    expect(find.text('Ko‘rib chiqish'), findsNothing);
  });

  testWidgets('Reviewer can approve a pending request', (tester) async {
    final repo = _FakeRepo();
    await tester.pumpWidget(_app(
        UserModel(id: 9, name: 'HR', canReviewDayOffRequests: true), repo));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ko‘rib chiqish'));
    await tester.pumpAndSettle();
    expect(find.text('Barotova Madina'), findsOneWidget);

    await tester.tap(find.text('Tasdiqlash'));
    await tester.pumpAndSettle();
    expect(repo.reviewed, ['7:approve']);
  });
}
