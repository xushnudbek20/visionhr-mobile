import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:hr_mobile/core/network/api_error.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/features/dashboard/models/inout_model.dart';
import 'package:hr_mobile/features/dashboard/presentation/dashboard_provider.dart';
import 'package:hr_mobile/features/dashboard/presentation/widgets/inout_list.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

class AttendanceMonth {
  AttendanceMonth(DateTime month, List<InOutModel> records) {
    for (final record in records) {
      final date = DateTime.tryParse(record.createdAt)?.toLocal();
      if (date == null ||
          date.year != month.year ||
          date.month != month.month) {
        continue;
      }
      (days[date.day] ??= []).add(record);
    }
    for (final events in days.values) {
      events.sort((a, b) =>
          DateTime.parse(a.createdAt).compareTo(DateTime.parse(b.createdAt)));
    }
  }

  final days = <int, List<InOutModel>>{};
  int get attended =>
      days.values.where((events) => events.any((e) => e.type == 'in')).length;
  int get total =>
      days.values.fold(0, (count, events) => count + events.length);
}

final monthlyAttendanceProvider = FutureProvider.autoDispose
    .family<AttendanceMonth, DateTime>((ref, month) async {
  final userId = ref.watch(authProvider.select((auth) => auth.user?.id));
  if (userId == null) throw 'Hisobotni ko‘rish uchun hisobga kiring';
  final fmt = DateFormat('yyyy-MM-dd');
  final logs = await ref.watch(dashboardRepositoryProvider).getAttendanceLogs(
      userId: userId,
      fromDate: fmt.format(month),
      toDate: fmt.format(DateTime(month.year, month.month + 1, 0)));
  return AttendanceMonth(month, logs);
});

class MonthlyReportScreen extends ConsumerStatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  ConsumerState<MonthlyReportScreen> createState() =>
      _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends ConsumerState<MonthlyReportScreen> {
  late final today = DateUtils.dateOnly(ref.read(attendanceClockProvider)());
  late DateTime month = DateTime(today.year, today.month);
  int? selection;

  void moveMonth(int offset) => setState(() {
        month = DateTime(month.year, month.month + offset);
        selection = null;
      });

  @override
  Widget build(BuildContext context) {
    final provider = monthlyAttendanceProvider(month);
    final result = ref.watch(provider);
    ref.listen(provider, (_, next) {
      final error = next.error;
      if (error is DioException && error.response?.statusCode == 401) {
        ref.read(authProvider.notifier).logout();
      }
    });
    ref.listen(authProvider.select((a) => a.user?.id), (before, after) {
      if (before != after) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
    final isCurrent = month.month == today.month && month.year == today.year;
    final name = Desk.monthNames[month.month - 1];
    return Scaffold(
      backgroundColor: Desk.paper,
      appBar: AppBar(
          backgroundColor: Desk.night,
          foregroundColor: Colors.white,
          leading: BackButton(onPressed: () => Navigator.maybePop(context)),
          titleSpacing: 0,
          title: Text('Oylik davomat', style: Desk.title(18, Colors.white)),
          actions: [
            _monthButton(Icons.chevron_left, 'Oldingi oy', () => moveMonth(-1)),
            _monthButton(Icons.chevron_right, 'Keyingi oy',
                isCurrent ? null : () => moveMonth(1)),
            const SizedBox(width: 8),
          ]),
      body: RefreshIndicator(
          onRefresh: () async {
            try {
              ref.invalidate(provider);
              await ref.read(provider.future);
            } catch (_) {/* Error is displayed below. */}
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ColoredBox(
                        color: Desk.night,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 2, 22, 12),
                          child: Row(children: [
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text('${month.year}',
                                      style: Desk.title(
                                          15, const Color(0xffc4c9f0))),
                                  const SizedBox(height: 3),
                                  Text(name,
                                      style: Desk.title(39, Colors.white)),
                                ])),
                            Image.asset('assets/desk/calendar.webp',
                                height: 102,
                                width: 110,
                                excludeFromSemantics: true),
                          ]),
                        )),
                    result.when(
                      skipLoadingOnRefresh: false,
                      loading: () => const Padding(
                          padding: EdgeInsets.all(36),
                          child: Center(child: CircularProgressIndicator())),
                      error: (error, _) => Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(children: [
                            Text(apiErrorMessage(error)),
                            const SizedBox(height: 8),
                            TextButton(
                                onPressed: () => ref.invalidate(provider),
                                child: const Text('Qayta urinish')),
                          ])),
                      data: (report) {
                        final lastDayWithData = report.days.keys.fold(
                            1, (latest, day) => day > latest ? day : latest);
                        final day = selection ??
                            (isCurrent ? today.day : lastDayWithData);
                        final events = report.days[day] ?? const <InOutModel>[];
                        return SafeArea(
                            top: false,
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(18, 17, 18, 28),
                              child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                              child: _metric(
                                                  '${report.attended} kun',
                                                  'Ishga kelgan',
                                                  Desk.mint,
                                                  Icons.login_rounded)),
                                          const SizedBox(width: 10),
                                          Expanded(
                                              child: _metric(
                                                  '${report.total} ta',
                                                  'Jami qaydlar',
                                                  Desk.lavender,
                                                  Icons
                                                      .format_list_bulleted_rounded)),
                                        ]),
                                    const SizedBox(height: 17),
                                    _Calendar(
                                        month: month,
                                        today: today,
                                        selected: day,
                                        days: report.days,
                                        onSelect: (value) =>
                                            setState(() => selection = value)),
                                    const SizedBox(height: 20),
                                    InOutList(
                                        title: Desk.weekdayDate(DateTime(
                                            month.year, month.month, day)),
                                        logs: events,
                                        emptyMessage: report.total == 0
                                            ? 'Bu oyda hali davomat qaydi yo‘q.'
                                            : 'Bu kunda davomat qaydi yo‘q.'),
                                  ]),
                            ));
                      },
                    ),
                  ]),
            )),
          )),
    );
  }

  Widget _monthButton(IconData icon, String label, VoidCallback? onPressed) =>
      IconButton(
        tooltip: label,
        onPressed: onPressed,
        style: IconButton.styleFrom(
            backgroundColor: const Color(0xff434a6c),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xff383d5b),
            disabledForegroundColor: const Color(0xff8a90aa)),
        icon: Icon(icon),
      );

  Widget _metric(String value, String label, Color color, IconData icon) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: Desk.ink),
          const SizedBox(height: 8),
          Text(value, style: Desk.title(27)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Desk.ink, fontSize: 13)),
        ]),
      );
}

class _Calendar extends StatelessWidget {
  const _Calendar(
      {required this.month,
      required this.today,
      required this.selected,
      required this.days,
      required this.onSelect});
  final DateTime month, today;
  final int selected;
  final Map<int, List<InOutModel>> days;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final offset = month.weekday - 1;
    final count = DateTime(month.year, month.month + 1, 0).day;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
          side: const BorderSide(color: Desk.line),
          borderRadius: BorderRadius.circular(20)),
      child: Padding(
          padding: const EdgeInsets.fromLTRB(9, 13, 9, 9),
          child: Column(children: [
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(children: [
                  Expanded(child: Text('Taqvim', style: Desk.title(18))),
                  const Icon(Icons.circle, size: 7, color: Desk.green),
                  const SizedBox(width: 5),
                  const Text('Qayd bor',
                      style: TextStyle(color: Desk.muted, fontSize: 12))
                ])),
            const SizedBox(height: 12),
            Table(children: [
              TableRow(children: [
                for (final label in const [
                  'Du',
                  'Se',
                  'Ch',
                  'Pa',
                  'Ju',
                  'Sh',
                  'Ya'
                ])
                  Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Center(
                          child: Text(label,
                              style: const TextStyle(
                                  fontSize: 12, color: Desk.muted))))
              ]),
              for (int start = 1 - offset; start <= count; start += 7)
                TableRow(children: [
                  for (int d = start; d < start + 7; d++)
                    if (d < 1 || d > count)
                      const SizedBox.shrink()
                    else
                      _dayCell(d)
                ]),
            ]),
          ])),
    );
  }

  Widget _dayCell(int day) {
    final date = DateTime(month.year, month.month, day);
    final current = day == selected;
    final hasData = days.containsKey(day);
    final future = date.isAfter(today);
    return Semantics(
      button: true,
      selected: current,
      enabled: !future,
      label: '${Desk.date(date)}${hasData ? ', qayd bor' : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: future ? null : () => onSelect(day),
        child: ExcludeSemantics(
            child: Container(
          constraints: const BoxConstraints(minHeight: 43),
          margin: const EdgeInsets.all(1),
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
              color: current ? Desk.ink : null,
              borderRadius: BorderRadius.circular(11)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text('$day',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: current || hasData
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: current
                        ? Colors.white
                        : future
                            ? const Color(0xff949c9a)
                            : Desk.ink)),
            const SizedBox(height: 3),
            SizedBox.square(
                dimension: 4,
                child: hasData
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: current ? Desk.mint : Desk.green))
                    : null),
          ]),
        )),
      ),
    );
  }
}
