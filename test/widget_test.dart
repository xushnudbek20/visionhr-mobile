import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hr_mobile/features/dashboard/presentation/widgets/action_card.dart';
import 'package:hr_mobile/features/dashboard/presentation/widgets/stats_row.dart';
import 'package:hr_mobile/features/dashboard/presentation/widgets/user_card.dart';
import 'package:hr_mobile/features/dashboard/presentation/widgets/inout_list.dart';
import 'package:hr_mobile/features/auth/models/user_model.dart';

void main() {
  testWidgets('Action card shows the current attendance action',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ActionCard(onWorkStatus: 1, onAction: () {})),
    ));
    expect(find.text('Ishni yakunlash'), findsOneWidget);
    expect(find.text('Hozir\nishdasiz'), findsOneWidget);
  });

  testWidgets('Dashboard cards fit a narrow screen with larger text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                UserCard(
                  user: UserModel(id: 1, name: 'Abdulaziz Muhammadaliyev'),
                  details: const {
                    'location': {'name': 'Markaziy filial, Toshkent shahri'}
                  },
                ),
                ActionCard(onWorkStatus: 0, onAction: () {}),
                const StatsRow(firstIn: '08:30', lastOut: '18:15'),
                const InOutList(logs: []),
              ]),
            ),
          ),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
  });
}
