import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/core/network/api_error.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

class SalaryItem {
  SalaryItem(this.isBonus, Map<String, dynamic> j)
      : date = j['date'] as String?,
        reason = (j['reason'] ?? j['comment'] ?? '') as String,
        category = j['fine_bonus_type_name'] as String?,
        amount = _num(j['amount']);
  final bool isBonus;
  final String? date;
  final String reason;
  final String? category;
  final double amount;
}

class SalaryReportView {
  SalaryReportView(Map<String, dynamic> j)
      : month = j['month'] as int,
        statusLabel = '${j['status_label']}',
        paymentStatus = '${j['payment_status']}',
        base = _num(j['base_salary']),
        bonus = _num(j['bonus_total']),
        kpi = _num(j['kpi_total']),
        fine = _num(j['fine_total']),
        offDays = _num(j['off_days_amount']),
        net = _num(j['net_salary']),
        paid = _num(j['paid_total']),
        remaining = _num(j['remaining']),
        workedDays = j['worked_days'] as int? ?? 0,
        totalDays = j['total_work_days'] as int? ?? 0,
        items = [
          for (final b in (j['bonus_items'] as List? ?? []))
            SalaryItem(true, Map<String, dynamic>.from(b)),
          for (final f in (j['fine_items'] as List? ?? []))
            SalaryItem(false, Map<String, dynamic>.from(f)),
        ]..sort((a, b) => (b.date ?? '').compareTo(a.date ?? ''));

  final int month;
  final String statusLabel, paymentStatus;
  final double base, bonus, kpi, fine, offDays, net, paid, remaining;
  final int workedDays, totalDays;
  final List<SalaryItem> items;
}

final mySalaryProvider = FutureProvider.autoDispose
    .family<List<SalaryReportView>, int>((ref, year) async {
  final res = await ref
      .watch(dioProvider)
      .get('/hr/my/salary', queryParameters: {'year': year});
  return [
    for (final r in (res.data['data']['reports'] as List))
      SalaryReportView(Map<String, dynamic>.from(r)),
  ];
});

String money(double v) {
  final s = v.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
    b.write(s[i]);
  }
  return "${v < 0 ? '−' : ''}$b so‘m";
}

class MySalaryScreen extends ConsumerStatefulWidget {
  const MySalaryScreen({super.key});

  @override
  ConsumerState<MySalaryScreen> createState() => _MySalaryScreenState();
}

class _MySalaryScreenState extends ConsumerState<MySalaryScreen> {
  final int _thisYear = DateTime.now().year;
  late int _year = _thisYear;
  int? _month;

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(mySalaryProvider(_year));
    return Scaffold(
      backgroundColor: Desk.paper,
      appBar: AppBar(
        backgroundColor: Desk.night,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Text('Mening oyligim', style: Desk.title(18, Colors.white)),
        actions: [
          IconButton(
              tooltip: 'Oldingi yil',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() {
                    _year--;
                    _month = null;
                  })),
          Center(child: Text('$_year', style: Desk.title(15, Colors.white))),
          IconButton(
              tooltip: 'Keyingi yil',
              icon: const Icon(Icons.chevron_right),
              onPressed: _year >= _thisYear
                  ? null
                  : () => setState(() {
                        _year++;
                        _month = null;
                      })),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(mySalaryProvider(_year).future),
        child: result.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(children: [
            Padding(
                padding: const EdgeInsets.all(24),
                child: Text(apiErrorMessage(e)))
          ]),
          data: (reports) {
            if (reports.isEmpty) {
              return ListView(children: [
                Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                        '$_year-yil uchun oylik hisoblanmagan.\nHR hisoblagach shu yerda ko‘rinadi.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Desk.muted)))
              ]);
            }
            final r = reports.firstWhere((x) => x.month == _month,
                orElse: () => reports.first);
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final x in reports)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(Desk.monthNames[x.month - 1]),
                            selected: x.month == r.month,
                            onSelected: (_) => setState(() => _month = x.month),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _Summary(r),
                const SizedBox(height: 16),
                _Breakdown(r),
                const SizedBox(height: 22),
                Text('Bonus va jarimalar', style: Desk.title(17)),
                const SizedBox(height: 10),
                if (r.items.isEmpty)
                  const Text('Bu oyda bonus yoki jarima yo‘q',
                      style: TextStyle(color: Desk.muted))
                else
                  for (final i in r.items) _ItemTile(i),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.r);
  final SalaryReportView r;

  @override
  Widget build(BuildContext context) {
    final payment = switch (r.paymentStatus) {
      'paid' => 'To‘langan',
      'partial' => 'Qisman to‘langan',
      _ => 'To‘lanmagan',
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: Desk.night, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Hisoblangan · ${r.statusLabel}',
            style: const TextStyle(color: Color(0xffc4c9f0), fontSize: 13)),
        const SizedBox(height: 4),
        Text(money(r.net), style: Desk.title(30, Colors.white)),
        const SizedBox(height: 4),
        Text('${r.workedDays}/${r.totalDays} kun ishlangan',
            style: const TextStyle(color: Color(0xffc4c9f0), fontSize: 13)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _kv('To‘langan', money(r.paid), payment)),
          Expanded(child: _kv('Qoldiq', money(r.remaining), null)),
        ]),
      ]),
    );
  }

  Widget _kv(String k, String v, String? sub) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: const TextStyle(color: Color(0xffc4c9f0), fontSize: 12)),
        Text(v, style: Desk.title(16, Colors.white)),
        if (sub != null)
          Text(sub, style: const TextStyle(color: Desk.mint, fontSize: 12)),
      ]);
}

class _Breakdown extends StatelessWidget {
  const _Breakdown(this.r);
  final SalaryReportView r;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, double, int)>[
      ('Asosiy maosh', r.base, 0),
      if (r.kpi > 0) ('KPI', r.kpi, 1),
      if (r.bonus - r.kpi > 0) ('Bonuslar', r.bonus - r.kpi, 1),
      if (r.offDays > 0) ('Dam olish kunlari', r.offDays, -1),
      if (r.fine > 0) ('Jarimalar', r.fine, -1),
    ];
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Desk.line),
          borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        for (final (label, value, sign) in rows)
          ListTile(
            dense: true,
            title: Text(label, style: const TextStyle(color: Desk.muted)),
            trailing: Text(
                '${sign > 0 ? '+ ' : sign < 0 ? '− ' : ''}${money(value)}',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: sign > 0
                        ? Desk.green
                        : sign < 0
                            ? const Color(0xff9c2b19)
                            : Desk.ink)),
          ),
        const Divider(height: 1, color: Desk.line),
        ListTile(
          title: Text('Jami', style: Desk.title(15)),
          trailing: Text(money(r.net), style: Desk.title(15)),
        ),
      ]),
    );
  }
}

class _ItemTile extends StatelessWidget {
  const _ItemTile(this.i);
  final SalaryItem i;

  @override
  Widget build(BuildContext context) {
    final color = i.isBonus ? Desk.green : const Color(0xff9c2b19);
    final date = i.date == null
        ? ''
        : '${i.date!.substring(8, 10)}.${i.date!.substring(5, 7)}';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Desk.line),
          borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Icon(i.isBonus ? Icons.trending_up : Icons.trending_down,
            color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(i.reason, maxLines: 2, overflow: TextOverflow.ellipsis),
          Text([date, if (i.category != null) i.category!].join(' · '),
              style: const TextStyle(color: Desk.muted, fontSize: 12)),
        ])),
        Text('${i.isBonus ? '+' : '−'} ${money(i.amount)}',
            style: TextStyle(color: color, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}
