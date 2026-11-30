// Render with: flutter test --update-goldens tool/davomat_preview.dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const ink = Color(0xff142b30);
const quiet = Color(0xff536569);
const canvas = Color(0xfffafaf6);
const border = Color(0xffd7ded8);

enum Moment {
  before(
      '08:45',
      'Hali ishni\nboshlamadingiz',
      'Bugun kirish qaydi yo‘q.',
      'Ishni boshlash',
      Icons.login_rounded,
      Color(0xfffde3a9),
      Color(0xff543514),
      Color(0xffcb853b),
      Color(0xfffff3d3)),
  working(
      '12:30',
      'Hozir\nishdasiz',
      'Ishni soat 09:04 da boshladingiz.',
      'Ishni yakunlash',
      Icons.logout_rounded,
      Color(0xff006657),
      Colors.white,
      Color(0xff64b99b),
      Color(0xffeff7b5)),
  finished(
      '18:06',
      'Ishni\nyakunladingiz',
      'Chiqish vaqtingiz — 18:02.',
      'Ishni qayta boshlash',
      Icons.replay_rounded,
      Color(0xff292e55),
      Colors.white,
      Color(0xff8389bd),
      Color(0xffe7dbff));

  const Moment(this.clock, this.title, this.fact, this.action, this.icon,
      this.bg, this.fg, this.detail, this.light);
  final String clock, title, fact, action;
  final IconData icon;
  final Color bg, fg, detail, light;
}

Text label(String text, double size, Color color,
        {bool heavy = false, double? tracking, double height = 1.22}) =>
    Text(text,
        style: TextStyle(
            fontFamily: heavy ? 'Manrope Study' : 'Inter Study',
            fontSize: size,
            color: color,
            fontWeight: heavy ? FontWeight.w800 : FontWeight.w400,
            height: height,
            letterSpacing: tracking ?? (size >= 28 ? -1.45 : 0)));

/// A small architectural window. Morning, daylight and dusk share one silhouette.
class DayWindow extends CustomPainter {
  const DayWindow(this.moment);
  final Moment moment;

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / 146, size.height / 129);
    final arch = Path()
      ..moveTo(5, 121)
      ..lineTo(5, 69)
      ..arcToPoint(const Offset(133, 69), radius: const Radius.circular(64))
      ..lineTo(133, 121)
      ..close();
    final p = Paint();
    c.save();
    c.clipPath(arch);
    c.drawRect(const Rect.fromLTWH(0, 0, 146, 129),
        p..color = moment.detail.withValues(alpha: .28));
    final sun = switch (moment) {
      Moment.before => const Offset(38, 88),
      Moment.working => const Offset(81, 37),
      Moment.finished => const Offset(76, 45)
    };
    final orb = Path()..addOval(Rect.fromCircle(center: sun, radius: 19));
    final stars = moment == Moment.finished;
    if (stars) {
      final moon = Path.combine(
          PathOperation.difference,
          orb,
          Path()
            ..addOval(Rect.fromCircle(
                center: sun + const Offset(10, -7), radius: 18)));
      c.drawPath(moon, p..color = moment.light);
      for (final star in [
        const Offset(35, 51),
        const Offset(99, 74),
        const Offset(48, 30)
      ]) {
        c.drawLine(
            star - const Offset(3, 0),
            star + const Offset(3, 0),
            p
              ..color = moment.light
              ..strokeWidth = 1);
        c.drawLine(star - const Offset(0, 3), star + const Offset(0, 3), p);
      }
    } else {
      c.drawPath(orb, p..color = moment.light);
      for (var i = 0; i < 12; i++) {
        final direction =
            Offset(math.cos(i * math.pi / 6), math.sin(i * math.pi / 6));
        c.drawLine(
            sun + direction * 23, sun + direction * 27, p..strokeWidth = 1.1);
      }
    }
    final back = Path()
      ..moveTo(0, 96)
      ..lineTo(94, 67)
      ..lineTo(147, 92)
      ..lineTo(147, 130)
      ..lineTo(0, 130)
      ..close();
    c.drawPath(back, p..color = moment.detail);
    final front = Path()
      ..moveTo(0, 103)
      ..lineTo(151, 82)
      ..lineTo(151, 130)
      ..lineTo(0, 130)
      ..close();
    c.drawPath(front, p..color = Color.lerp(moment.bg, ink, .6)!);
    c.clipPath(front);
    for (var i = -10; i < 18; i++) {
      c.drawLine(
          Offset(72 + i * 4.5, 82),
          Offset(35 + i * 18.0, 129),
          p
            ..color = moment.detail
            ..strokeWidth = .8);
    }
    c.restore();
    c.drawPath(
        arch,
        p
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..color = moment.detail);
    c.restore();
  }

  @override
  bool shouldRepaint(DayWindow old) => old.moment != moment;
}

class ProfilePreview extends StatelessWidget {
  const ProfilePreview(this.moment, {super.key});
  final Moment moment;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
        color: canvas,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(22, 13, 20, 0),
              child: Row(children: [
                label(moment.clock, 11, ink, heavy: true),
                const Spacer(),
                const Icon(Icons.signal_cellular_alt_rounded,
                    size: 14, color: ink),
                const SizedBox(width: 3),
                const Icon(Icons.wifi_rounded, size: 13, color: ink),
                const SizedBox(width: 3),
                const Icon(Icons.battery_full, size: 14, color: ink)
              ])),
          Padding(
              padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
              child: Row(children: [
                Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: const Color(0xffe1e9e3),
                        borderRadius: BorderRadius.circular(14)),
                    child: label('AK', 15, ink, heavy: true)),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      label('Aziza Karimova', 16, ink, heavy: true),
                      const SizedBox(height: 3),
                      label('Toshkent filiali', 12, quiet)
                    ])),
                const Icon(Icons.logout_rounded, color: quiet, size: 20)
              ])),
          Expanded(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _status(),
                        const SizedBox(height: 23),
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Row(children: [
                              Expanded(
                                  child: label('Bugungi smena', 16, ink,
                                      heavy: true)),
                              const Icon(Icons.schedule_outlined,
                                  size: 16, color: quiet),
                              const SizedBox(width: 5),
                              label('09:00 – 18:00', 15, ink)
                            ])),
                        const SizedBox(height: 16),
                        const Divider(height: 1, color: border),
                        const SizedBox(height: 19),
                        Padding(
                            padding: const EdgeInsets.only(left: 3),
                            child: label('Davomat qaydlari', 19, ink,
                                heavy: true)),
                        const SizedBox(height: 14),
                        if (moment == Moment.before)
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 14, horizontal: 12),
                              decoration: BoxDecoration(
                                  color: const Color(0xffeef1ec),
                                  borderRadius: BorderRadius.circular(11)),
                              child: Row(children: [
                                const Icon(Icons.event_note_outlined,
                                    color: quiet, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: label(
                                        'Ishni boshlaganingizda birinchi qayd shu yerda ko‘rinadi.',
                                        13,
                                        quiet))
                              ]))
                        else ...[
                          _event(Icons.login_rounded, 'Ish boshlandi', '09:04',
                              true),
                          if (moment == Moment.finished)
                            _event(Icons.logout_rounded, 'Ish yakunlandi',
                                '18:02', false)
                        ]
                      ]))),
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Center(
                  child: Container(
                      width: 75,
                      height: 3,
                      decoration: BoxDecoration(
                          color: ink, borderRadius: BorderRadius.circular(9)))))
        ]));
  }

  Widget _status() => DecoratedBox(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19), color: moment.bg),
      child: Stack(children: [
        Positioned(
            top: 10,
            right: 7,
            child: CustomPaint(
                size: const Size(131, 116), painter: DayWindow(moment))),
        Padding(
            padding: const EdgeInsets.fromLTRB(19, 21, 19, 17),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  label('30 noyabr', 15, moment.fg, heavy: true),
                  const SizedBox(height: 1),
                  label('Dushanba', 12, moment.fg),
                  const SizedBox(height: 58),
                  label(moment.title, 37, moment.fg, heavy: true, height: 1.04),
                  const SizedBox(height: 9),
                  label(moment.fact, 14, moment.fg),
                  const SizedBox(height: 20),
                  Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 13),
                      decoration: BoxDecoration(
                          color: moment == Moment.before ? ink : moment.light,
                          borderRadius: BorderRadius.circular(11)),
                      child: Row(children: [
                        Icon(moment.icon,
                            size: 20,
                            color:
                                moment == Moment.before ? Colors.white : ink),
                        const SizedBox(width: 9),
                        Expanded(
                            child: label(moment.action, 15,
                                moment == Moment.before ? Colors.white : ink,
                                heavy: true)),
                        Icon(Icons.arrow_forward_rounded,
                            size: 18,
                            color: moment == Moment.before ? Colors.white : ink)
                      ]))
                ]))
      ]));
  Widget _event(IconData icon, String title, String time, bool arrival) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(children: [
            Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: arrival
                        ? const Color(0xffdaebe3)
                        : const Color(0xffe6e5ef)),
                child: Icon(icon,
                    size: 15,
                    color: arrival
                        ? const Color(0xff195b4e)
                        : const Color(0xff424969))),
            const SizedBox(width: 10),
            Expanded(child: label(title, 14, ink)),
            label(time, 15, ink, heavy: true)
          ]));
}

Future<void> loadFont(String name, String path) async {
  await (FontLoader(name)..addFont(rootBundle.load(path))).load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => Future.wait([
        loadFont('Inter Study', 'assets/fonts/Inter-Regular.ttf'),
        loadFont('Manrope Study', 'assets/fonts/Manrope-ExtraBold.ttf'),
        loadFont('MaterialIcons', 'fonts/MaterialIcons-Regular.otf')
      ]));
  testWidgets('Three attendance states', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1124, 722);
    addTearDown(tester.view.reset);
    final board = ColoredBox(
        color: const Color(0xffd6ddd7),
        child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              for (final state in Moment.values) ...[
                if (state != Moment.before) const SizedBox(width: 14),
                Expanded(
                    child: RepaintBoundary(
                        key: ValueKey(state),
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(23),
                            child: ProfilePreview(state))))
              ]
            ])));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: board)));
    await tester.pumpAndSettle();
    for (final state in Moment.values) {
      await expectLater(find.byKey(ValueKey(state)),
          matchesGoldenFile('../screenshots/tanlov/holat-${state.name}.png'));
    }
    await expectLater(find.byWidget(board),
        matchesGoldenFile('../screenshots/tanlov/davomat-holati.png'));
  });
}
