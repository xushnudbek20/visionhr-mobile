// flutter test --update-goldens tool/face_screen_test.dart
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hr_mobile/features/dashboard/presentation/liveness/liveness_provider.dart';
import 'package:hr_mobile/features/dashboard/presentation/liveness/liveness_screen.dart';
import 'package:hr_mobile/features/dashboard/repository/dashboard_repository.dart';
import 'package:hr_mobile/shared/theme/app_theme.dart';

class _TestCamera extends LivenessNotifier {
  _TestCamera(Ref ref) : super(DashboardRepository(Dio()), ref);

  @override
  Future<void> initializeCamera() async {
    show(LivenessPhase.detectingFace);
  }

  void show(LivenessPhase phase, {String? error}) {
    state = LivenessState(
        phase: phase,
        isInitializing: false,
        isFaceDetected: phase == LivenessPhase.checkingHeadRight,
        isProcessing: phase == LivenessPhase.capturing ||
            phase == LivenessPhase.uploading,
        success: phase == LivenessPhase.complete,
        message: error);
  }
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
  });

  testWidgets(
      'Guidance follows the camera, handles denial and returns after check-in',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('google_mlkit_face_detector'), (_) async => null);
    late _TestCamera camera;
    await tester.pumpWidget(ProviderScope(
        overrides: [
          livenessProvider.overrideWith((ref) => camera = _TestCamera(ref)),
        ],
        child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Builder(
                builder: (context) => Scaffold(
                    body: Center(
                        child: TextButton(
                            onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                    builder: (_) => const LivenessScreen(
                                        type: 'in', locationId: 1))),
                            child: const Text('Ishni boshlash'))))))));
    await tester.tap(find.text('Ishni boshlash'));
    await tester.pumpAndSettle();
    expect(find.text('Yuzingizni ramkaga joylang'), findsOneWidget);
    camera.show(LivenessPhase.error, error: 'Kamera ruxsati berilmadi');
    await tester.pump();
    expect(find.text('Kamera sozlamalari'), findsOneWidget);
    await tester.tap(find.text('Kamerani yoqish'));
    await tester.pump();
    expect(find.text('1/4-qadam'), findsOneWidget);
    camera.show(LivenessPhase.checkingHeadRight);
    await tester.runAsync(() => GoogleFonts.pendingFonts());
    await tester.pumpAndSettle();
    expect(find.text('2/4-qadam'), findsOneWidget);
    await expectLater(find.byType(LivenessScreen),
        matchesGoldenFile('../screenshots/ish-stolim/yuzni-tasdiqlash.png'));

    for (final (phase, title) in [
      (LivenessPhase.checkingHeadCenter, 'Kameraga to‘g‘ri qarang'),
      (LivenessPhase.checkingStability, 'Harakatsiz turing'),
      (LivenessPhase.capturing, 'Surat olinmoqda'),
      (LivenessPhase.uploading, 'Davomat yuborilmoqda'),
    ]) {
      camera.show(phase);
      await tester.pump();
      expect(find.text(title), findsOneWidget);
    }
    await Navigator.of(tester.element(find.byType(LivenessScreen))).maybePop();
    await tester.pump();
    expect(find.byType(LivenessScreen), findsOneWidget);
    camera.show(LivenessPhase.complete);
    await tester.pump();
    expect(find.text('Ishni boshladingiz'), findsOneWidget);
    await tester.runAsync(() => precacheImage(
        const AssetImage('assets/desk/scene-working.jpg'),
        tester.element(find.byType(LivenessScreen))));
    await tester.pump();
    await expectLater(find.byType(LivenessScreen),
        matchesGoldenFile('../screenshots/ish-stolim/yuz-tasdiqlandi.png'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Ishni boshlash'), findsOneWidget);
  });
}
