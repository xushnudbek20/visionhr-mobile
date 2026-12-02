import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/features/dashboard/presentation/liveness/liveness_provider.dart';
import 'package:hr_mobile/shared/theme/desk.dart';
import 'package:hr_mobile/shared/widgets/permission_guide_dialog.dart';

class LivenessScreen extends ConsumerStatefulWidget {
  const LivenessScreen(
      {super.key, required this.type, required this.locationId});
  final String type;
  final int locationId;

  @override
  ConsumerState<LivenessScreen> createState() => _LivenessScreenState();
}

class _LivenessScreenState extends ConsumerState<LivenessScreen> {
  Timer? _returnTimer;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final notifier = ref.read(livenessProvider.notifier);
      notifier.setAttendanceParams(
          type: widget.type, locationId: widget.locationId);
      notifier.initializeCamera();
    });
  }

  @override
  void dispose() {
    _returnTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(livenessProvider);
    final notifier = ref.read(livenessProvider.notifier);
    ref.listen(livenessProvider.select((s) => s.success), (_, success) {
      if (success) {
        _returnTimer ??= Timer(const Duration(seconds: 2), () {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) {
            Navigator.of(context).pop();
          }
        });
      }
    });

    final phase = state.phase;
    final entry = widget.type == 'in';
    final denied = notifier.cameraPermissionDenied;
    final completed = phase == LivenessPhase.complete;
    final failed = phase == LivenessPhase.error;
    final step = switch (phase) {
      LivenessPhase.detectingFace => 1,
      LivenessPhase.checkingHeadRight => 2,
      LivenessPhase.checkingHeadCenter => 3,
      LivenessPhase.checkingStability || LivenessPhase.capturing => 4,
      _ => 0,
    };
    final (heading, hint) = switch (phase) {
      LivenessPhase.initializing => (
          'Kamera ochilmoqda',
          'Old kamera tayyor bo‘lishini kuting.'
        ),
      LivenessPhase.detectingFace when state.isFaceDetected => (
          'Yuzingiz ko‘rindi',
          'Bir zum kameraga qarab turing.'
        ),
      LivenessPhase.detectingFace => (
          'Yuzingizni kameraga qarating',
          'Yorug‘ joyda telefonni ko‘z balandligida ushlang.'
        ),
      LivenessPhase.checkingHeadRight => (
          'Boshingizni yon tomonga buring',
          'O‘ngga yoki chapga — qaysi qulay bo‘lsa. Telefon joyida tursin.'
        ),
      LivenessPhase.checkingHeadCenter => (
          'Kameraga to‘g‘ri qarang',
          'Boshingizni qaytarib, kameraga qarang.'
        ),
      LivenessPhase.checkingStability => (
          'Harakatsiz turing',
          'Surat avtomatik olinadi.'
        ),
      LivenessPhase.capturing => (
          'Surat olinmoqda',
          'Yana bir zum qimirlamay turing.'
        ),
      LivenessPhase.uploading => (
          'Davomat yuborilmoqda',
          'Qayd saqlanishini kuting.'
        ),
      LivenessPhase.complete => (
          entry ? 'Ishni boshladingiz' : 'Ishni yakunladingiz',
          entry ? 'Kirish vaqtingiz saqlandi.' : 'Chiqish vaqtingiz saqlandi.'
        ),
      LivenessPhase.error => (
          denied ? 'Kamera ruxsati kerak' : 'Tekshiruv yakunlanmadi',
          denied
              ? 'Yuzni tasdiqlash uchun Vision HR ilovasiga kameradan foydalanishga ruxsat bering.'
              : state.message ?? 'Profilga qaytib, davomat holatini tekshiring.'
        ),
    };
    final tint = failed
        ? Desk.peach
        : completed && !entry
            ? Desk.lavender
            : Desk.mint;

    return PopScope(
        canPop: !state.isProcessing,
        child: Scaffold(
          backgroundColor: Desk.paper,
          appBar: AppBar(
            backgroundColor: tint,
            foregroundColor: Desk.ink,
            surfaceTintColor: Colors.transparent,
            leading: IconButton(
                tooltip: 'Profilga qaytish',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: state.isProcessing
                    ? null
                    : () => Navigator.of(context).maybePop()),
            titleSpacing: 0,
            title: Text(entry ? 'Ishga kirish' : 'Ishdan chiqish',
                style: Desk.title(18)),
          ),
          body: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Center(
                    child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ColoredBox(
                            color: tint,
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(22, 10, 22, 22),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      const Icon(
                                          Icons.center_focus_strong_rounded,
                                          size: 17,
                                          color: Desk.ink),
                                      const SizedBox(width: 7),
                                      Expanded(
                                          child: Text('Yuzni tasdiqlash',
                                              style: Desk.title(13))),
                                      if (step > 0)
                                        Text('$step/4-qadam',
                                            style: Desk.title(13)),
                                    ]),
                                    const SizedBox(height: 12),
                                    Semantics(
                                        liveRegion: true,
                                        header: true,
                                        child: Text(heading,
                                            style: Desk.title(33))),
                                    const SizedBox(height: 8),
                                    Text(hint,
                                        style: const TextStyle(
                                            color: Desk.ink,
                                            fontSize: 14,
                                            height: 1.4)),
                                  ]),
                            )),
                        if (completed)
                          AspectRatio(
                              aspectRatio: 2.35,
                              child: Image.asset(
                                  entry
                                      ? 'assets/desk/scene-working.jpg'
                                      : 'assets/desk/scene-finished.jpg',
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true))
                        else if (failed)
                          Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(children: [
                                if (denied) ...[
                                  DeskButton('Kamerani yoqish',
                                      icon: Icons.camera_alt_outlined,
                                      onPressed: notifier.initializeCamera),
                                  const SizedBox(height: 8),
                                  TextButton(
                                      onPressed: () =>
                                          showPermissionGuideDialog(
                                              context, 'Kamera'),
                                      child: const Text('Kamera sozlamalari')),
                                ] else
                                  DeskButton('Profilga qaytish',
                                      icon: Icons.person_outline,
                                      onPressed: () =>
                                          Navigator.of(context).maybePop()),
                              ]))
                        else
                          Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(18, 16, 18, 22),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _CameraWindow(
                                      controller: notifier.controller,
                                      state: state),
                                  if (step > 0 ||
                                      phase == LivenessPhase.uploading) ...[
                                    const SizedBox(height: 20),
                                    _Steps(
                                        current: step,
                                        allDone:
                                            phase == LivenessPhase.uploading),
                                  ],
                                ],
                              )),
                      ]),
                )),
              )),
        ));
  }
}

class _CameraWindow extends StatelessWidget {
  const _CameraWindow({required this.controller, required this.state});
  final CameraController? controller;
  final LivenessState state;

  @override
  Widget build(BuildContext context) {
    final camera = controller;
    final waiting = state.phase == LivenessPhase.initializing ||
        state.phase == LivenessPhase.uploading;
    final size = MediaQuery.sizeOf(context);
    final height = (size.height * .48).clamp(210.0, 460.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
          height: height,
          child: Stack(fit: StackFit.expand, children: [
            const ColoredBox(color: Desk.night),
            if (camera != null && camera.value.isInitialized)
              ValueListenableBuilder<CameraValue>(
                  valueListenable: camera,
                  child: CameraPreview(camera),
                  builder: (context, value, preview) {
                    final orientation = value.lockedCaptureOrientation ??
                        value.deviceOrientation;
                    final portrait =
                        orientation == DeviceOrientation.portraitUp ||
                            orientation == DeviceOrientation.portraitDown;
                    final ratio =
                        portrait ? 1 / value.aspectRatio : value.aspectRatio;
                    return FittedBox(
                        fit: BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(
                            width: 400 * ratio, height: 400, child: preview));
                  }),
            if (!waiting)
              CustomPaint(
                  painter: _FaceGuide(
                      state.isFaceDetected ? Desk.mint : Colors.white))
            else
              const ColoredBox(
                  color: Color(0x660e1920),
                  child: Center(
                      child: CircularProgressIndicator(color: Desk.mint))),
          ])),
    );
  }
}

class _FaceGuide extends CustomPainter {
  const _FaceGuide(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final width = math.min(size.width * .70, size.height * .64);
    final oval = Rect.fromCenter(
        center: size.center(Offset.zero), width: width, height: width * 1.34);
    final mask = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(oval);
    canvas.drawPath(mask, Paint()..color = const Color(0x590c1b20));
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color;
    canvas.drawOval(oval, stroke);
    stroke.strokeWidth = 5;
    stroke.strokeCap = StrokeCap.round;
    for (final angle in [-.5, 0.0, .5, 1.0]) {
      canvas.drawArc(oval, angle * math.pi - .13, .26, false, stroke);
    }
  }

  @override
  bool shouldRepaint(_FaceGuide oldDelegate) => color != oldDelegate.color;
}

class _Steps extends StatelessWidget {
  const _Steps({required this.current, required this.allDone});
  final int current;
  final bool allDone;

  @override
  Widget build(BuildContext context) {
    const steps = ['Yuz', 'Burish', 'Markaz', 'Surat'];
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < steps.length; i++) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(
            child: Semantics(
          selected: current == i + 1,
          label:
              allDone || i + 1 < current ? '${steps[i]}, bajarildi' : steps[i],
          child: ExcludeSemantics(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Container(
                    height: 5,
                    decoration: BoxDecoration(
                        color: allDone || i < current ? Desk.green : Desk.line,
                        borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 8),
                Text(steps[i],
                    style: Desk.title(
                        13, allDone || i < current ? Desk.ink : Desk.muted)),
              ])),
        )),
      ],
    ]);
  }
}
