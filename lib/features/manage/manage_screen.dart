import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/core/network/api_error.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/features/day_off/day_off_screen.dart';
import 'package:hr_mobile/features/manage/add_employee_screen.dart';
import 'package:hr_mobile/features/manage/fine_bonus_screen.dart';
import 'package:hr_mobile/features/manage/manage_repository.dart';
import 'package:hr_mobile/features/manage/salaries_screen.dart';
import 'package:hr_mobile/features/manage/vacancies_screen.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

String _hm(DateTime? t) => t == null
    ? '—'
    : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Direktor / HR: bugungi keldi-ketdi nazorati va xodim qo'shish.
class ManageScreen extends ConsumerStatefulWidget {
  const ManageScreen({super.key});

  @override
  ConsumerState<ManageScreen> createState() => _ManageScreenState();
}

enum _Filter { all, working, left, absent, late }

class _ManageScreenState extends ConsumerState<ManageScreen> {
  DateTime _date = _dayOnly(DateTime.now());
  _Filter _filter = _Filter.all;
  String _query = '';

  bool get _isToday => _date == _dayOnly(DateTime.now());

  void _shift(int days) => setState(() {
        _date = _date.add(Duration(days: days));
        _filter = _Filter.all;
      });

  Future<void> _addEmployee() async {
    final added = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const AddEmployeeScreen()));
    if (added == true) ref.invalidate(staffDayProvider(_date));
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final day = ref.watch(staffDayProvider(_date));

    return Scaffold(
      backgroundColor: Desk.paper,
      appBar: AppBar(
        backgroundColor: Desk.night,
        foregroundColor: Colors.white,
        title: Text('Boshqaruv', style: Desk.title(18, Colors.white)),
        actions: [
          IconButton(
              tooltip: 'Oldingi kun',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => _shift(-1)),
          Center(
              child: Text(_isToday ? 'Bugun' : Desk.date(_date),
                  style: Desk.title(15, Colors.white))),
          IconButton(
              tooltip: 'Keyingi kun',
              icon: const Icon(Icons.chevron_right),
              onPressed: _isToday ? null : () => _shift(1)),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Desk.green,
        foregroundColor: Colors.white,
        onPressed: _addEmployee,
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Xodim qo‘shish'),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(staffDayProvider(_date).future),
        child: day.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(children: [
            Padding(
                padding: const EdgeInsets.all(24),
                child: Text(apiErrorMessage(e))),
          ]),
          data: (d) {
            final rows = d.employees.where((r) {
              final okFilter = switch (_filter) {
                _Filter.all => true,
                _Filter.working => r.state == StaffState.working,
                _Filter.left => r.state == StaffState.left,
                _Filter.absent => r.state == StaffState.absent,
                _Filter.late => r.isLate,
              };
              return okFilter &&
                  (_query.isEmpty ||
                      r.name.toLowerCase().contains(_query.toLowerCase()));
            }).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                _Summary(day: d, isToday: _isToday),
                const SizedBox(height: 14),
                const _QuickActions(),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (final f in _Filter.values)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(switch (f) {
                            _Filter.all => 'Hammasi (${d.count('total')})',
                            _Filter.working => 'Ishda (${d.count('working')})',
                            _Filter.left => 'Ketgan (${d.count('left')})',
                            _Filter.absent => 'Kelmagan (${d.count('absent')})',
                            _Filter.late => 'Kechikkan (${d.count('late')})',
                          }),
                          selected: _filter == f,
                          onSelected: (_) => setState(() => _filter = f),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 10),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Xodimni qidirish',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Desk.line)),
                  ),
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
                const SizedBox(height: 12),
                if (user?.canReviewDayOffRequests == true)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: Desk.peach,
                      borderRadius: BorderRadius.circular(14),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        leading: const Icon(Icons.beach_access_outlined,
                            color: Desk.night),
                        title: Text('Dam olish so‘rovlari',
                            style: Desk.title(15, Desk.night)),
                        subtitle: const Text('Tasdiqlash yoki rad etish'),
                        trailing: const Icon(Icons.arrow_forward_rounded),
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => const DayOffScreen())),
                      ),
                    ),
                  ),
                if (rows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                        d.employees.isEmpty
                            ? 'Hali xodim qo‘shilmagan.\n“Xodim qo‘shish” tugmasini bosing.'
                            : 'Bu ro‘yxatda hech kim yo‘q.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Desk.muted)),
                  ),
                for (final r in rows) _StaffTile(row: r),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.day, required this.isToday});
  final StaffDay day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    Widget box(String label, int value, Color bg, Color fg) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
                color: bg, borderRadius: BorderRadius.circular(16)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$value', style: Desk.title(26, fg)),
              const SizedBox(height: 2),
              Text(label,
                  style: TextStyle(
                      color: fg, fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
          ),
        );

    return Column(children: [
      Row(children: [
        box('Keldi', day.count('present'), Desk.mint, Desk.green),
        const SizedBox(width: 8),
        box('Kechikdi', day.count('late'), const Color(0xfffff1dc),
            const Color(0xffa35a00)),
        const SizedBox(width: 8),
        box('Kelmadi', day.count('absent'), const Color(0xffffe4e4),
            const Color(0xffb42318)),
      ]),
      if (isToday) ...[
        const SizedBox(height: 8),
        Text(
            'Hozir ishda: ${day.count('working')} · ketgan: ${day.count('left')} · jami: ${day.count('total')}',
            style: const TextStyle(color: Desk.muted, fontSize: 13)),
      ],
    ]);
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    Widget tile(
            String label, IconData icon, Color bg, Widget Function() page) =>
        Expanded(
          child: Material(
            color: bg,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => page())),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                child: Column(children: [
                  Icon(icon, color: Desk.night),
                  const SizedBox(height: 6),
                  Text(label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Desk.night,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        );

    return Row(children: [
      tile('Oyliklar', Icons.payments_outlined, Desk.lavender,
          () => const SalariesScreen()),
      const SizedBox(width: 8),
      tile('Bonus / Jarima', Icons.swap_vert_rounded, Desk.peach,
          () => const FineBonusScreen()),
      const SizedBox(width: 8),
      tile('Vakansiyalar', Icons.work_outline_rounded, Desk.mint,
          () => const VacanciesScreen()),
    ]);
  }
}

class _StaffTile extends StatelessWidget {
  const _StaffTile({required this.row});
  final StaffRow row;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (row.state) {
      StaffState.working => ('Ishda', Desk.mint, Desk.green),
      StaffState.left => ('Ketgan', Desk.lavender, Desk.night),
      StaffState.absent => (
          'Kelmagan',
          const Color(0xffffe4e4),
          const Color(0xffb42318)
        ),
    };
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Desk.line)),
      color: Colors.white,
      child: ListTile(
        onTap: () => _showDetails(context),
        leading: CircleAvatar(
          backgroundColor: bg,
          foregroundColor: fg,
          child: Text(row.name.isEmpty ? '?' : row.name[0].toUpperCase()),
        ),
        title:
            Text(row.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          row.state == StaffState.absent
              ? (row.position ?? row.locations.join(', '))
              : 'Keldi ${_hm(row.firstIn)}'
                  '${row.lastOut != null ? ' · Ketdi ${_hm(row.lastOut)}' : ''}'
                  '${row.isLate ? ' · ${row.lateMinutes} daq. kech' : ''}',
          style: TextStyle(
              color: row.isLate ? const Color(0xffa35a00) : Desk.muted),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration:
              BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
          child: Text(label,
              style: TextStyle(
                  color: fg, fontSize: 12, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  void _showDetails(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Desk.paper,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(row.name, style: Desk.title(20)),
              if (row.position != null || row.locations.isNotEmpty)
                Text(
                    [if (row.position != null) row.position!, ...row.locations]
                        .join(' · '),
                    style: const TextStyle(color: Desk.muted)),
              if (row.phone != null && row.phone!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(row.phone!,
                      style: const TextStyle(color: Desk.muted)),
                ),
              const SizedBox(height: 14),
              if (row.events.isEmpty)
                const Text('Bu kunda davomat qaydi yo‘q.')
              else
                for (final e in row.events)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: Icon(
                        e.type == 'in'
                            ? Icons.login_rounded
                            : Icons.logout_rounded,
                        color: e.type == 'in' ? Desk.green : Desk.night),
                    title: Text(e.type == 'in' ? 'Keldi' : 'Ketdi'),
                    subtitle: e.location == null ? null : Text(e.location!),
                    trailing: Text(_hm(e.time), style: Desk.title(16)),
                  ),
              if (row.isLate)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Kechikish: ${row.lateMinutes} daqiqa',
                      style: const TextStyle(
                          color: Color(0xffa35a00),
                          fontWeight: FontWeight.w600)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
