// Render the three design studies with flutter test --update-goldens tool/design_options.dart.
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const ink = Color(0xff12392f);
const leaf = Color(0xffc6f58a);
const paper = Color(0xfff4f3ed);
const faint = Color(0xff52685e);
const chalk = Color(0xfffcfaf6);
const terra = Color(0xffac482b);
const night = Color(0xff14151b);
const panel = Color(0xff22232d);
const lilac = Color(0xffc9bdff);
const storm = Color(0xffb2b2c2);
const line = Color(0xffd6dbcd);
const gutter = EdgeInsets.symmetric(horizontal: 21);
const white = Colors.white;

enum Study { pass, atelier, orbit }

Text type(String value, double size, Color color,
        {bool bold = false,
        double? tracking,
        double height = 1.16,
        String? font}) =>
    Text(value,
        style: TextStyle(
            fontFamily: font ?? (bold ? 'Head' : 'Body'),
            fontSize: size,
            color: color,
            letterSpacing: tracking ?? (size >= 30 ? -1.8 : 0),
            height: height,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w400));
Widget gap(double height) => SizedBox(height: height);
Widget inset(Widget w) => Padding(padding: gutter, child: w);
Widget rule(Color color) => Container(height: 1, color: color);
Widget badge(String text, Color fg, Color bg) => DecoratedBox(
    decoration:
        BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
    child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.circle, size: 6, color: fg),
          const SizedBox(width: 5),
          type(text, 10, fg, bold: true)
        ])));
Widget brand(Color c, {String suffix = ''}) => Row(children: [
      Icon(Icons.blur_linear_rounded, size: 22, color: c),
      const SizedBox(width: 6),
      type('VisionHR', 18, c, bold: true, tracking: -.8),
      const Spacer(),
      if (suffix.isNotEmpty) type(suffix, 11, c)
    ]);
Widget button(String label, Color bg, Color fg,
        {double radius = 9, IconData icon = Icons.arrow_forward}) =>
    Container(
        height: 49,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(radius)),
        child: Row(children: [
          type(label, 15, fg, bold: true),
          const Spacer(),
          Icon(icon, color: fg, size: 20)
        ]));
Widget field(String label, Color fg, Color border,
        {Color? fill, bool password = false, bool underline = false}) =>
    Container(
        height: 50,
        padding: EdgeInsets.symmetric(horizontal: underline ? 0 : 13),
        decoration: BoxDecoration(
            color: fill,
            border: underline
                ? Border(bottom: BorderSide(color: border))
                : Border.all(color: border),
            borderRadius: underline ? null : BorderRadius.circular(8)),
        child: Row(children: [
          type(label, 14, fg),
          const Spacer(),
          if (password) Icon(Icons.visibility_outlined, size: 18, color: fg)
        ]));
Widget profile(Color fg, Color soft, Color accent) => Row(children: [
      CircleAvatar(
          radius: 19,
          backgroundColor: accent,
          child: type('AK', 13, fg, bold: true)),
      const SizedBox(width: 10),
      Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            type('Aziza Karimova', 15, fg, bold: true),
            gap(2),
            type('Xodim', 11, soft)
          ])),
      Icon(Icons.logout_rounded, size: 18, color: soft)
    ]);
Widget entry(Color fg, Color soft, Color accent) => Row(children: [
      Container(
          width: 32,
          height: 36,
          decoration: BoxDecoration(
              color: accent, borderRadius: BorderRadius.circular(8)),
          child: Icon(Icons.south_west_rounded, size: 18, color: fg)),
      const SizedBox(width: 10),
      Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
            type('Ishga keldi', 14, fg, bold: true),
            type('Toshkent filiali', 11, soft)
          ])),
      type('09:04', 15, fg, bold: true)
    ]);
Widget column(List<Widget> children) =>
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
Widget section(String title, String val, Color fg, Color soft) =>
    Row(children: [
      Expanded(child: type(title, 18, fg, bold: true)),
      type(val, 11, soft)
    ]);
Widget timePair(Color fg, Color soft) => Row(children: [
      for (final record in [
        ('Birinchi kelish', '09:04'),
        ('Oxirgi ketish', '—')
      ])
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              type(record.$1, 11, soft),
              gap(5),
              type(record.$2, 25, fg, bold: true)
            ]))
    ]);

// A clock face pressed into the printed pass. No data encoded in the decorative marks.
class Dial extends CustomPainter {
  const Dial(this.foreground, {this.orbit = false});
  final Color foreground;
  final bool orbit;
  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2 - 4;
    final center = size.center(Offset.zero);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..color = foreground;
    Offset point(double angle, double r) =>
        center + Offset(math.sin(angle) * r, -math.cos(angle) * r);
    if (orbit) {
      pen.strokeWidth = 1;
      pen.color = foreground.withValues(alpha: .22);
      canvas.drawCircle(center, radius, pen);
      canvas.drawCircle(center, radius - 14, pen);
      for (var i = 0; i < 76; i++) {
        final angle = i * math.pi * 2 / 76;
        pen.color = i < 47 ? foreground : foreground.withValues(alpha: .17);
        pen.strokeWidth = i % 4 == 0 ? 2.5 : 1.4;
        canvas.drawLine(
            point(angle, radius - 5), point(angle, radius - 12), pen);
      }
      return;
    }
    for (var i = 0; i < 60; i++) {
      final a = i * math.pi / 30;
      pen.color = foreground.withValues(alpha: i % 5 == 0 ? 0.95 : 0.55);
      pen.strokeWidth = i % 5 == 0 ? 3 : 1;
      canvas.drawLine(
          point(a, radius), point(a, radius * (i % 5 == 0 ? 0.83 : 0.94)), pen);
    }
    pen.color = foreground;
    pen.strokeWidth = 4;
    canvas.drawLine(center, point(math.pi * .39, radius * .70), pen);
    canvas.drawLine(center, point(math.pi * 1.55, radius * .49), pen);
    canvas.drawCircle(center, 4, Paint()..color = foreground);
  }

  @override
  bool shouldRepaint(Dial old) =>
      old.foreground != foreground || old.orbit != orbit;
}

Widget dial(double size, Color c, {bool orbit = false}) =>
    CustomPaint(size: Size.square(size), painter: Dial(c, orbit: orbit));

class Perforation extends CustomPainter {
  const Perforation(this.background, this.stroke);
  final Color background, stroke;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.height / 2;
    final paint = Paint()
      ..color = stroke
      ..strokeWidth = 1;
    for (double x = 11; x < size.width - 10; x += 7) {
      canvas.drawLine(Offset(x, center), Offset(x + 3, center), paint);
    }
    paint.color = background;
    for (final x in [0.0, size.width]) {
      canvas.drawCircle(Offset(x, center), 7, paint);
    }
  }

  @override
  bool shouldRepaint(Perforation old) =>
      old.background != background || old.stroke != stroke;
}

Widget tear(Color background, Color stroke) => SizedBox(
    height: 17,
    width: double.infinity,
    child: CustomPaint(painter: Perforation(background, stroke)));
Widget passCover() => Container(
    height: 192,
    clipBehavior: Clip.antiAlias,
    decoration:
        BoxDecoration(color: ink, borderRadius: BorderRadius.circular(13)),
    child: Stack(children: [
      Positioned(right: -16, top: -28, child: dial(220, leaf)),
      Positioned(
          top: 19,
          left: 16,
          child: type('VISION HR', 9, leaf, bold: true, tracking: 2)),
      Positioned(
          bottom: 16,
          left: 16,
          child: type('Ish vaqti', 32, white, bold: true)),
    ]));
Widget passLogin() => ColoredBox(
    color: paper,
    child: Padding(
        padding: gutter,
        child: column([
          gap(18),
          brand(ink),
          gap(26),
          passCover(),
          gap(28),
          type('Hisobga kirish', 34, ink, bold: true),
          gap(8),
          type('Kompaniyangiz bergan login va parolni kiriting.', 13, faint),
          gap(21),
          field('Login', ink, line, fill: chalk),
          gap(10),
          field('Parol', ink, line, password: true, fill: chalk),
          gap(16),
          button('Kirish', ink, white),
        ])));
Widget passHome() => ColoredBox(
    color: paper,
    child: Padding(
        padding: gutter,
        child: column([
          gap(16),
          profile(ink, faint, const Color(0xffdbe7d2)),
          gap(22),
          type('Bugungi smena', 31, ink, bold: true),
          gap(14),
          Container(
              decoration: BoxDecoration(
                  color: ink, borderRadius: BorderRadius.circular(14)),
              clipBehavior: Clip.antiAlias,
              child: column([
                Padding(
                    padding: const EdgeInsets.fromLTRB(17, 17, 17, 6),
                    child: column([
                      Row(children: [
                        Expanded(
                            child: type('29 NOYABR', 11, leaf,
                                bold: true, tracking: 1.2)),
                        badge('Ishlamoqda', leaf, const Color(0xff305446))
                      ]),
                      gap(20),
                      type('09:00 – 18:00', 32, white, bold: true),
                      gap(6),
                      Row(children: [
                        const Icon(Icons.location_on_outlined,
                            color: leaf, size: 15),
                        const SizedBox(width: 5),
                        type('Toshkent filiali', 13, white)
                      ]),
                      gap(8)
                    ])),
                tear(paper, const Color(0xff789889)),
                Padding(
                    padding: const EdgeInsets.fromLTRB(14, 7, 14, 14),
                    child: button('Ishni yakunlash', leaf, ink,
                        icon: Icons.logout_rounded))
              ])),
          gap(22),
          timePair(ink, faint),
          gap(20),
          rule(line),
          gap(16),
          section('Qaydlar', 'Bugun', ink, faint),
          gap(16),
          entry(ink, faint, const Color(0xffdfe8db))
        ])));

const charcoal = Color(0xff332b26);
const sand = Color(0xfff7f2e8);
const ash = Color(0xff71675e);
const stone = Color(0xffd0c4b4);
Widget editorial(String s, double size) =>
    type(s, size, charcoal, font: 'Editorial', tracking: -1.6, height: 1.03);
final courtyard =
    MemoryImage(File('screenshots/tanlov/hovli.jpg').readAsBytesSync());
Widget building(double height) => SizedBox(
    height: height,
    width: double.infinity,
    child: Image(
        image: courtyard,
        fit: BoxFit.cover,
        alignment: const Alignment(.25, .25)));
Widget atelierLogin() => ColoredBox(
    color: sand,
    child: column([
      gap(18),
      inset(brand(charcoal)),
      gap(16),
      building(218),
      gap(25),
      inset(column([
        editorial('Xush kelibsiz.', 39),
        gap(9),
        type('Davomat uchun hisobingizga kiring.', 13, ash),
        gap(11),
        field('Login', charcoal, stone, underline: true),
        field('Parol', charcoal, stone, password: true, underline: true),
        gap(20),
        button('Hisobga kirish', terra, white, radius: 2)
      ]))
    ]));
Widget atelierHome() => ColoredBox(
    color: sand,
    child: column([
      gap(18),
      inset(brand(charcoal, suffix: '29 noyabr')),
      gap(17),
      inset(rule(stone)),
      gap(23),
      inset(column([
        type('Xodim', 12, ash),
        gap(5),
        editorial('Aziza Karimova', 37),
        gap(17)
      ])),
      building(91),
      gap(18),
      inset(column([
        Row(children: [
          Expanded(child: type('Toshkent filiali', 14, charcoal, bold: true)),
          badge('Ishlamoqda', terra, const Color(0xffefddcb))
        ]),
        gap(18),
        type('Ish grafigi', 12, ash),
        gap(4),
        editorial('09:00 — 18:00', 31),
        gap(14),
        button('Ishni yakunlash', terra, white, radius: 2),
        gap(20),
        rule(stone),
        gap(15),
        timePair(charcoal, ash),
        gap(16),
        rule(stone),
        gap(14),
        section('Bugungi qayd', '1 ta', charcoal, ash),
        gap(12),
        entry(charcoal, ash, const Color(0xffe9dfd1))
      ]))
    ]));

class Ribbon extends CustomPainter {
  const Ribbon();
  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width * .5, s.height * .50);
    const turns = 105;
    // An inclined torus with a twisted elliptic cross section.
    for (var i = 0; i < turns; i++) {
      final a = i * 2 * math.pi / turns;
      final path = Path();
      for (var j = 0; j <= 50; j++) {
        final b = 2 * math.pi * j / 50;
        final r = 1 + .36 * math.cos(b);
        final x = r * math.cos(a);
        final y = r * math.sin(a);
        final z = .38 * math.sin(b) + .35 * math.sin(2 * a);
        final px = x * .91 - y * .20;
        final py = x * .24 + y * .56 - z * .80;
        final point = center + Offset(px * s.width * .34, py * s.height * .48);
        if (j == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      final lit = (1 + math.sin(a - .85)) / 2;
      c.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = Color.lerp(
                    const Color(0xff5d48bc), const Color(0xffe4d7ff), lit)!
                .withValues(alpha: .82));
    }
  }

  @override
  bool shouldRepaint(Ribbon old) => false;
}

Widget orbitLogin() => ColoredBox(
    color: night,
    child: Padding(
        padding: gutter,
        child: column([
          gap(18),
          brand(white),
          gap(16),
          const SizedBox(
              height: 198,
              width: double.infinity,
              child: CustomPaint(painter: Ribbon())),
          gap(14),
          type('Hisobga kirish', 32, white, bold: true),
          gap(9),
          type('Davomatni qayd etish uchun tizimga kiring.', 13, storm),
          gap(19),
          field('Login', white, const Color(0xff555565), fill: panel),
          gap(10),
          field('Parol', white, const Color(0xff555565),
              fill: panel, password: true),
          gap(19),
          button('Kirish', lilac, night, radius: 30)
        ])));
Widget orbitHome() => ColoredBox(
    color: night,
    child: Padding(
        padding: gutter,
        child: column([
          gap(15),
          Row(children: [
            Expanded(child: type('Aziza Karimova', 17, white, bold: true)),
            type('29 noyabr', 12, storm)
          ]),
          gap(4),
          type('Xodim  ·  Toshkent filiali', 12, storm),
          gap(17),
          rule(const Color(0xff40414d)),
          gap(17),
          Row(children: [
            Expanded(child: type('Bugungi smena', 21, white, bold: true)),
            badge('Ishlamoqda', lilac, const Color(0xff373346))
          ]),
          gap(4),
          Center(
              child: SizedBox(
                  height: 211,
                  width: 211,
                  child: Stack(alignment: Alignment.center, children: [
                    dial(197, lilac, orbit: true),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      type('Birinchi kelish', 12, storm),
                      gap(4),
                      type('09:04', 39, white, bold: true),
                      gap(6),
                      const Icon(Icons.south_west, size: 17, color: lilac)
                    ])
                  ]))),
          gap(3),
          button('Ishni yakunlash', lilac, night,
              radius: 30, icon: Icons.logout_rounded),
          gap(17),
          Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                  color: panel, borderRadius: BorderRadius.circular(14)),
              child: column([
                Row(children: [
                  const Icon(Icons.schedule, size: 15, color: lilac),
                  const SizedBox(width: 6),
                  type('Ish grafigi', 12, storm)
                ]),
                gap(9),
                type('09:00 — 18:00', 20, white, bold: true)
              ])),
          gap(19),
          section('Bugungi qayd', '1 ta', white, storm),
          gap(12),
          entry(white, storm, panel)
        ])));

Widget frame(Widget content, Color background) => Expanded(
    child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ColoredBox(
            color: background,
            child: column([
              Padding(
                  padding: const EdgeInsets.fromLTRB(18, 9, 18, 0),
                  child: Row(children: [
                    type('09:41', 10, background == night ? white : charcoal,
                        bold: true),
                    const Spacer(),
                    Icon(Icons.signal_cellular_alt,
                        size: 13,
                        color: background == night ? white : charcoal),
                    Icon(Icons.wifi,
                        size: 12,
                        color: background == night ? white : charcoal),
                    Icon(Icons.battery_full,
                        size: 14, color: background == night ? white : charcoal)
                  ])),
              Expanded(child: content),
              Center(
                  child: Container(
                      width: 79,
                      height: 3,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                          color: background == night ? storm : ash,
                          borderRadius: BorderRadius.circular(5))))
            ]))));
Widget board(Study study) {
  final (l, h, bg, mat) = switch (study) {
    Study.pass => (passLogin(), passHome(), paper, const Color(0xffbcc9b8)),
    Study.atelier => (
        atelierLogin(),
        atelierHome(),
        sand,
        const Color(0xffd1c1aa)
      ),
    Study.orbit => (orbitLogin(), orbitHome(), night, const Color(0xff68657c))
  };
  return ColoredBox(
      color: mat,
      child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            frame(l, bg),
            const SizedBox(width: 14),
            frame(h, bg)
          ])));
}

Future<void> font(String name, Future<ByteData> data) async {
  await (FontLoader(name)..addFont(data)).load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await Future.wait([
      font('Body', rootBundle.load('assets/fonts/Inter-Regular.ttf')),
      font('Head', rootBundle.load('assets/fonts/Manrope-ExtraBold.ttf')),
      font('MaterialIcons', rootBundle.load('fonts/MaterialIcons-Regular.otf')),
      font(
          'Editorial',
          File('/System/Library/Fonts/Supplemental/Georgia.ttf')
              .readAsBytes()
              .then((b) => ByteData.sublistView(b)))
    ]);
  });
  for (final study in Study.values) {
    testWidgets(study.name, (tester) async {
      tester.view.physicalSize = const Size(748, 685);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final page = board(study);
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      if (study == Study.atelier) {
        await tester.runAsync(() =>
            precacheImage(courtyard, tester.element(find.byType(Navigator))));
      }
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: page)));
      await tester.runAsync(() async {
        for (final element in find.byType(Image).evaluate()) {
          await precacheImage((element.widget as Image).image, element);
        }
      });
      await tester.pumpAndSettle();
      await expectLater(find.byWidget(page),
          matchesGoldenFile('../screenshots/tanlov/${study.name}.png'));
    });
  }
}
