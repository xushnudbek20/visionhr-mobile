import 'package:flutter/material.dart';
import 'package:hr_mobile/shared/widgets/vision_brand.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

class ActionCard extends StatelessWidget {
  const ActionCard(
      {super.key,
      required this.onWorkStatus,
      this.details,
      required this.onAction,
      this.isLoading = false,
      this.firstIn,
      this.date,
      this.lastOut,
      this.onLogout,
      this.hasLoadError = false});
  final int onWorkStatus;
  final Map<String, dynamic>? details;
  final VoidCallback onAction;
  final VoidCallback? onLogout;
  final bool isLoading;
  final bool hasLoadError;
  final DateTime? date;
  final DateTime? firstIn;
  final DateTime? lastOut;

  @override
  Widget build(BuildContext context) {
    final working = '${details?['on_work_status'] ?? onWorkStatus}' == '1';
    final finished = !working && lastOut != null;
    final unknown = details == null && hasLoadError;
    final scene = working
        ? 'working'
        : finished
            ? 'finished'
            : 'before';
    final bg = working
        ? Desk.mint
        : finished
            ? Desk.night
            : Desk.peach;
    final fg = finished ? Colors.white : Desk.ink;
    final rawDay = details?['today_work_day'] ?? details?['todayWorkDay'];
    final day = rawDay is List ? rawDay.firstOrNull : rawDay;
    final dayOff =
        day is Map && (day['type'] == 'off' || day['type'] == 'holiday');
    final heading = unknown
        ? 'Holat yuklanmadi'
        : working
            ? 'Hozir\nishdasiz'
            : finished
                ? 'Ishni\nyakunladingiz'
                : dayOff
                    ? 'Bugun dam\nolish kuni'
                    : hasLoadError
                        ? 'Hozir ishda\nemassiz'
                        : 'Hali ishni\nboshlamadingiz';
    final schedule =
        details?['employee_schedule'] ?? details?['employeeSchedule'];
    final start = schedule is Map ? schedule['start_time']?.toString() : null;
    final times = MaterialLocalizations.of(context);
    String clock(DateTime d) => times.formatTimeOfDay(TimeOfDay.fromDateTime(d),
        alwaysUse24HourFormat: true);
    final fact = unknown
        ? 'Sahifani yangilab ko‘ring.'
        : working && firstIn != null
            ? 'Birinchi kirish vaqtingiz — ${clock(firstIn!)}.'
            : finished
                ? 'Chiqish vaqtingiz — ${clock(lastOut!)}.'
                : !working && !dayOff && start != null && start.length >= 5
                    ? 'Smena soat ${start.substring(0, 5)} da boshlanadi.'
                    : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ColoredBox(
          color: bg,
          child: SafeArea(
              bottom: false,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 8, 0),
                        child: Row(children: [
                          VisionBrand(size: 20, color: fg),
                          const Spacer(),
                          if (onLogout != null)
                            IconButton(
                                tooltip: 'Chiqish',
                                onPressed: onLogout,
                                icon: Icon(Icons.logout_rounded,
                                    color: fg, size: 20)),
                        ])),
                    Padding(
                        padding: const EdgeInsets.fromLTRB(20, 15, 20, 16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Icon(
                                    working
                                        ? Icons.play_circle_outline
                                        : finished
                                            ? Icons.task_alt
                                            : Icons.schedule_rounded,
                                    size: 16,
                                    color: fg),
                                const SizedBox(width: 7),
                                Expanded(
                                    child: Text(
                                        Desk.weekdayDate(
                                            date ?? DateTime.now()),
                                        style: Desk.title(13, fg)))
                              ]),
                              const SizedBox(height: 8),
                              Text(heading, style: Desk.title(38, fg)),
                              if (fact != null) ...[
                                const SizedBox(height: 8),
                                Text(fact, style: TextStyle(color: fg))
                              ],
                              if (dayOff && (working || finished))
                                Text('Bugun dam olish kuni',
                                    style: TextStyle(color: fg)),
                            ])),
                    AspectRatio(
                        aspectRatio: 2.4,
                        child: Image.asset('assets/desk/scene-$scene.jpg',
                            fit: BoxFit.cover, excludeFromSemantics: true)),
                  ]))),
      Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
          child: DeskButton(
            isLoading
                ? 'Tekshirilmoqda…'
                : working
                    ? 'Ishni yakunlash'
                    : finished
                        ? 'Ishni qayta boshlash'
                        : 'Ishni boshlash',
            icon: working
                ? Icons.logout_rounded
                : finished
                    ? Icons.restart_alt
                    : Icons.login_rounded,
            busy: isLoading,
            light: finished,
            onPressed: unknown ? null : onAction,
          )),
    ]);
  }
}
