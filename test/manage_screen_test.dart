import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_mobile/features/auth/models/user_model.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/features/auth/repository/auth_repository.dart';
import 'package:hr_mobile/features/manage/add_employee_screen.dart';
import 'package:hr_mobile/features/manage/manage_repository.dart';
import 'package:hr_mobile/features/manage/manage_screen.dart';

class _FakeAuth extends AuthNotifier {
  _FakeAuth(UserModel user)
      : super(AuthRepository(Dio()), const FlutterSecureStorage()) {
    state =
        AuthState(isCheckingToken: false, isAuthenticated: true, user: user);
  }

  @override
  Future<void> checkToken() async {}
}

class _FakeRepo extends ManageRepository {
  _FakeRepo() : super(Dio());
  Map<String, dynamic>? added;

  @override
  Future<StaffDay> day(DateTime date) async => StaffDay({
        'summary': {
          'total': 3,
          'present': 2,
          'working': 1,
          'left': 1,
          'absent': 1,
          'late': 1,
          'late_minutes': 14,
        },
        'employees': [
          {
            'id': 1,
            'name': 'Aziz Karimov',
            'state': 'working',
            'first_in': '2026-12-02T09:14:00+05:00',
            'is_late': true,
            'late_minutes': 14,
            'events': [
              {'type': 'in', 'time': '2026-12-02T09:14:00+05:00'}
            ],
          },
          {
            'id': 2,
            'name': 'Bobur Aliyev',
            'state': 'left',
            'first_in': '2026-12-02T08:55:00+05:00',
            'last_out': '2026-12-02T18:01:00+05:00',
          },
          {
            'id': 3,
            'name': 'Ziyoda Rahimova',
            'state': 'absent',
            'position': 'Kassir'
          },
        ],
      });

  @override
  Future<EmployeeFormOptions> options() async => EmployeeFormOptions({
        'locations': [
          {'id': 5, 'name': 'Chilonzor'}
        ],
        'positions': [],
        'schedules': [
          {
            'id': 9,
            'name': 'Kunduzgi',
            'start_time': '09:00:00',
            'end_time': '18:00:00'
          }
        ],
      });

  @override
  Future<void> addEmployee({
    required String name,
    required String phone,
    required String login,
    required String password,
    List<int> locationIds = const [],
    int? scheduleId,
    int? positionId,
  }) async =>
      added = {'name': name, 'login': login, 'locations': locationIds};
}

UserModel _user({bool manager = true}) => UserModel(
    id: 1,
    name: 'Direktor',
    canManageStaff: manager,
    role: Role(name: 'admin'));

Widget _app(Widget home, _FakeRepo repo, {bool manager = true}) =>
    ProviderScope(
      overrides: [
        authProvider.overrideWith((ref) => _FakeAuth(_user(manager: manager))),
        manageRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(home: home),
    );

void main() {
  testWidgets('Boshqaruv: holatlar, filtr va tafsilot', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_app(const ManageScreen(), _FakeRepo()));
    await tester.pumpAndSettle();

    expect(find.text('Aziz Karimov'), findsOneWidget);
    expect(find.text('Ziyoda Rahimova'), findsOneWidget);
    expect(find.textContaining('14 daq. kech'), findsOneWidget);
    expect(find.text('Kelmagan (1)'), findsOneWidget);

    await tester.ensureVisible(find.text('Kelmagan (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kelmagan (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Aziz Karimov'), findsNothing);
    expect(find.text('Ziyoda Rahimova'), findsOneWidget);

    await tester.ensureVisible(find.text('Hammasi (3)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hammasi (3)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aziz Karimov'));
    await tester.pumpAndSettle();
    expect(find.text('Kechikish: 14 daqiqa'), findsOneWidget);
  });

  testWidgets('Xodim qo‘shish formasi backendga yuboradi', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    final repo = _FakeRepo();

    await tester.pumpWidget(_app(const AddEmployeeScreen(), repo));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Ism-familiya'), 'Yangi Xodim');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Telefon'), '+998901112233');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Login'), 'yangi_x');
    await tester.tap(find.text('Chilonzor'));
    await tester.tap(find.text('Xodimni qo‘shish'));
    await tester.pumpAndSettle();

    expect(repo.added, {
      'name': 'Yangi Xodim',
      'login': 'yangi_x',
      'locations': [5]
    });
    expect(find.text('Xodim qo‘shildi'), findsOneWidget);
  });
}
