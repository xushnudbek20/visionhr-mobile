// flutter test --update-goldens tool/desk_screens.dart
// assets/desk/calendar.webp was generated with built-in ImageGen using this prompt:
// A tiny 3D desk calendar with cream flip pages, two metal rings, a mint-green
// checkmark and a lavender triangular stand. Isolated on transparent background.
// A single tactile stationery object, front three-quarter view, warm side light
// and softly rounded edges. Centered, fully visible, filling the square.
// No text, numbers, ground plane or extra objects.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/features/auth/presentation/login_screen.dart';
import 'package:hr_mobile/features/dashboard/models/inout_model.dart';
import 'package:hr_mobile/features/dashboard/presentation/dashboard_provider.dart';
import 'package:hr_mobile/features/dashboard/presentation/dashboard_screen.dart';
import 'package:hr_mobile/features/dashboard/presentation/monthly_report_screen.dart';
import 'package:hr_mobile/features/dashboard/repository/dashboard_repository.dart';
import 'package:hr_mobile/main.dart';

final _demoDate = DateTime(2026, 11, 30, 12);

final _demoUser = {
  'id': 1,
  'name': 'Aziza Karimova',
  'on_work_status': 1,
  'role': {'name': 'employee', 'display_name': 'Xodim'},
};

Dio _demoApi() {
  final dio = Dio();
  dio.interceptors.add(InterceptorsWrapper(onRequest: (request, handler) {
    if (request.path == '/auth/me') {
      handler.resolve(
          Response(requestOptions: request, data: {'data': _demoUser}));
    } else if (request.path == '/auth/login') {
      expect(request.data, {'login': 'aziza', 'password': 'demo'});
      handler.resolve(Response(requestOptions: request, data: {
        'data': {'token': 'test-token', 'user': _demoUser}
      }));
    } else {
      handler.reject(
          DioException(requestOptions: request, error: 'Unexpected request'));
    }
  }));
  return dio;
}

class _DemoRepository extends DashboardRepository {
  _DemoRepository() : super(Dio());

  @override
  Future<List<InOutModel>> getAttendanceLogs(
      {required int userId,
      required String fromDate,
      required String toDate}) async {
    final start = DateTime.parse(fromDate);
    final end = DateTime.parse(toDate);
    if (start == end) {
      return [
        InOutModel(
            type: 'in',
            createdAt: DateTime(start.year, start.month, start.day, 9, 4)
                .toIso8601String())
      ];
    }
    return [
      for (var day = 1; day <= end.day; day++)
        if (DateTime(start.year, start.month, day).weekday <= 5 &&
            !DateTime(start.year, start.month, day).isAfter(_demoDate))
          for (final entry in [('in', 9, 4), ('out', 18, 2)])
            InOutModel(
                type: entry.$1,
                createdAt:
                    DateTime(start.year, start.month, day, entry.$2, entry.$3)
                        .toIso8601String()),
    ];
  }

  @override
  Future<Map<String, dynamic>> getUserDetails(int userId) async => {
        'on_work_status': 1,
        'locations': [
          {'name': 'Toshkent filiali'}
        ],
        'employee_schedule': {'start_time': '09:00:00', 'end_time': '18:00:00'},
      };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  setUpAll(() async {
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
    await (FontLoader('DeskManrope')
          ..addFont(rootBundle.load('assets/fonts/Manrope-ExtraBold.ttf')))
        .load();
    await (FontLoader('Inter')
          ..addFont(rootBundle.load('assets/fonts/Inter-Regular.ttf')))
        .load();
  });
  for (final login in [true, false]) {
    testWidgets(login ? 'Login screen' : 'Profile and monthly attendance',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // This widget test lives in tool/ alongside the other screenshot tests.
      // ignore: invalid_use_of_visible_for_testing_member
      FlutterSecureStorage.setMockInitialValues(
          login ? {} : {'token': 'test-token'});
      await tester.pumpWidget(ProviderScope(overrides: [
        attendanceClockProvider.overrideWithValue(() => _demoDate),
        dioProvider.overrideWithValue(_demoApi()),
        dashboardRepositoryProvider.overrideWithValue(_DemoRepository()),
      ], child: const MyApp()));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await GoogleFonts.pendingFonts();
        for (final element in find.byType(Image).evaluate()) {
          await precacheImage((element.widget as Image).image, element);
        }
      });
      await tester.pumpAndSettle();
      await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile(
              '../screenshots/ish-stolim/${login ? "login" : "profil"}.png'));
      if (login) {
        await tester.tap(find.text('Kirish'));
        await tester.pumpAndSettle();
        expect(find.text('Loginingizni kiriting'), findsOneWidget);
        expect(find.text('Parolingizni kiriting'), findsOneWidget);
        await tester.enterText(find.byType(TextFormField).at(0), 'aziza');
        await tester.enterText(find.byType(TextFormField).at(1), 'demo');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(find.byType(DashboardScreen), findsOneWidget);
      } else {
        await tester.tap(find.text('Oylik hisobot'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Oldingi oy'));
        await tester.pumpAndSettle();
        expect(find.text('Ishdan chiqish'), findsOneWidget);
        await tester.runAsync(() => precacheImage(
            const AssetImage('assets/desk/calendar.webp'),
            tester.element(find.byType(MonthlyReportScreen))));
        await tester.pumpAndSettle();
        await expectLater(find.byType(MonthlyReportScreen),
            matchesGoldenFile('../screenshots/ish-stolim/oylik-davomat.png'));
        final now = _demoDate;
        final earlier = DateTime(now.year, now.month - 1);
        final sunday = 1 + (7 - earlier.weekday);
        await tester.tap(find.text('$sunday'));
        await tester.pumpAndSettle();
        expect(find.text('Bu kunda davomat qaydi yo‘q.'), findsOneWidget);
        await tester.tap(find.byTooltip('Keyingi oy'));
        await tester.pumpAndSettle();
        expect(
            tester
                .widget<IconButton>(
                    find.widgetWithIcon(IconButton, Icons.chevron_right))
                .onPressed,
            isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Oylik hisobot'), findsOneWidget);
        await tester.tap(find.byTooltip('Chiqish'));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
      }
    });
  }
}
