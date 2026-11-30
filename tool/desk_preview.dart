// flutter test --update-goldens tool/desk_preview.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'davomat_preview.dart' show Moment, label, loadFont;

const _ink = Color(0xff16292c);
const _secondary = Color(0xff4d6062);
const _paper = Color(0xfffcfaf7);
const _hairline = Color(0xffd5dcd8);

extension on Moment {
  Color get tint => switch (this) {
        Moment.before => const Color(0xffffe5cb),
        Moment.working => const Color(0xffc4eddb),
        Moment.finished => const Color(0xff2f3556),
      };
  Color get text => this == Moment.finished ? Colors.white : _ink;
  Color get accent => switch (this) {
        Moment.before => const Color(0xff874521),
        Moment.working => const Color(0xff165e4a),
        Moment.finished => const Color(0xffd5d9ff),
      };
  String get heading => switch (this) {
        Moment.before => 'Hali ishni\nboshlamadingiz',
        Moment.working => 'Hozir\nishdasiz',
        Moment.finished => 'Ishni\nyakunladingiz',
      };
  IconData get stateIcon => switch (this) {
        Moment.before => Icons.pending_outlined,
        Moment.working => Icons.play_circle_outline_rounded,
        Moment.finished => Icons.task_alt_rounded,
      };
}

class DeskPage extends StatelessWidget {
  const DeskPage(this.state, this.scene, {super.key});
  final Moment state;
  final ImageProvider scene;

  @override
  Widget build(BuildContext context) {
    return Material(
        color: _paper,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ColoredBox(
              color: state.tint,
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                  child: Row(children: [
                    label(state.clock, 11, state.text, heavy: true),
                    const Spacer(),
                    Icon(Icons.signal_cellular_alt,
                        size: 14, color: state.text),
                    const SizedBox(width: 3),
                    Icon(Icons.wifi, size: 13, color: state.text),
                    const SizedBox(width: 3),
                    Icon(Icons.battery_full, size: 14, color: state.text)
                  ]))),
          Expanded(
              child: SingleChildScrollView(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                _masthead(),
                Padding(
                    padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _action(),
                          const SizedBox(height: 20),
                          Row(children: [
                            Container(
                                width: 36,
                                height: 36,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                    color: const Color(0xffe8ede7),
                                    borderRadius: BorderRadius.circular(13)),
                                child: label('AK', 13, _ink, heavy: true)),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  label('Aziza Karimova', 15, _ink,
                                      heavy: true),
                                  const SizedBox(height: 2),
                                  label('Toshkent filiali', 12, _secondary)
                                ])),
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  label('Ish grafigi', 11, _secondary),
                                  const SizedBox(height: 2),
                                  label('09:00–18:00', 13, _ink, heavy: true),
                                ])
                          ]),
                          const SizedBox(height: 16),
                          const Divider(height: 1, color: _hairline),
                          const SizedBox(height: 15),
                          label('Bugungi qaydlar', 17, _ink, heavy: true),
                          const SizedBox(height: 11),
                          if (state == Moment.before)
                            label(
                                'Bugun hali kirish qaydi yo‘q.', 13, _secondary)
                          else ...[
                            _event('Ish boshlandi', '09:04',
                                Icons.south_west_rounded),
                            if (state == Moment.finished)
                              _event('Ish yakunlandi', '18:02',
                                  Icons.north_east_rounded),
                          ],
                        ]))
              ]))),
          Center(
              child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  height: 3,
                  width: 74,
                  color: _ink))
        ]));
  }

  Widget _masthead() {
    return ColoredBox(
        color: state.tint,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(19, 4, 19, 0),
              child: Row(children: [
                label('VisionHR', 17, state.text, heavy: true, tracking: -.8),
                const Spacer(),
                Icon(Icons.logout_rounded, color: state.text, size: 19)
              ])),
          Padding(
              padding: const EdgeInsets.fromLTRB(19, 24, 19, 13),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(state.stateIcon, color: state.accent, size: 15),
                      const SizedBox(width: 6),
                      label('Dushanba, 30 noyabr', 12, state.accent,
                          heavy: true)
                    ]),
                    const SizedBox(height: 9),
                    label(state.heading, 38, state.text,
                        heavy: true, tracking: -1.65, height: 1.01),
                    const SizedBox(height: 8),
                    label(
                        state == Moment.before
                            ? 'Smena soat 09:00 da boshlanadi.'
                            : state.fact,
                        14,
                        state.text),
                  ])),
          SizedBox(
              height: 156,
              width: double.infinity,
              child: Image(
                  image: scene,
                  fit: BoxFit.cover,
                  alignment: const Alignment(.38, 0),
                  excludeFromSemantics: true)),
        ]));
  }

  Widget _action() {
    final done = state == Moment.finished;
    final color = done ? _ink : Colors.white;
    return Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
            color: done ? const Color(0xffe6e7f2) : _ink,
            borderRadius: BorderRadius.circular(15)),
        child: Row(children: [
          Icon(state.icon, size: 19, color: color),
          const SizedBox(width: 9),
          Expanded(child: label(state.action, 15, color, heavy: true)),
          Icon(Icons.arrow_forward_rounded, size: 19, color: color)
        ]));
  }

  Widget _event(String title, String time, IconData icon) {
    return Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(children: [
          Container(
              height: 25,
              width: 25,
              decoration: const BoxDecoration(
                  color: Color(0xffe9efea), shape: BoxShape.circle),
              child: Icon(icon, size: 14, color: _ink)),
          const SizedBox(width: 8),
          Expanded(child: label(title, 13, _secondary)),
          label(time, 14, _ink, heavy: true)
        ]));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => Future.wait([
        loadFont('Inter Study', 'assets/fonts/Inter-Regular.ttf'),
        loadFont('Manrope Study', 'assets/fonts/Manrope-ExtraBold.ttf'),
        loadFont('MaterialIcons', 'fonts/MaterialIcons-Regular.otf')
      ]));
  testWidgets('A desk at each attendance state', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1130, 750);
    addTearDown(tester.view.reset);
    final images = {
      for (final s in Moment.values)
        s: MemoryImage(File('screenshots/tanlov/stol/scene-${s.name}.jpg')
            .readAsBytesSync())
    };
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await tester.runAsync(() => Future.wait(images.values.map((image) =>
        precacheImage(image, tester.element(find.byType(Navigator))))));
    final board = ColoredBox(
        color: const Color(0xffd7d9d5),
        child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              for (final s in Moment.values) ...[
                if (s != Moment.before) const SizedBox(width: 14),
                Expanded(
                    child: RepaintBoundary(
                        key: ValueKey(s),
                        child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: DeskPage(s, images[s]!)))),
              ]
            ])));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: board)));
    await tester.pumpAndSettle();
    for (final s in Moment.values) {
      await expectLater(find.byKey(ValueKey(s)),
          matchesGoldenFile('../screenshots/tanlov/stol/${s.name}.png'));
    }
    await expectLater(find.byWidget(board),
        matchesGoldenFile('../screenshots/tanlov/stol/uch-holat.png'));
  });
}
