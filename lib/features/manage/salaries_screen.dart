import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/core/network/api_error.dart';
import 'package:hr_mobile/features/finance/my_salary.dart' show money;
import 'package:hr_mobile/features/manage/hr_repository.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

/// Direktor / HR: oy bo'yicha barcha xodimlar oyligi va to'lov berish.
class SalariesScreen extends ConsumerStatefulWidget {
  const SalariesScreen({super.key});

  @override
  ConsumerState<SalariesScreen> createState() => _SalariesScreenState();
}

class _SalariesScreenState extends ConsumerState<SalariesScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  (int, int) get _key => (_month.year, _month.month);

  bool get _isCurrent =>
      _month.year == DateTime.now().year &&
      _month.month == DateTime.now().month;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(salariesProvider(_key));
    return Scaffold(
      backgroundColor: Desk.paper,
      appBar: AppBar(
        backgroundColor: Desk.night,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Text('Oyliklar', style: Desk.title(18, Colors.white)),
        actions: [
          IconButton(
              tooltip: 'Oldingi oy',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(
                  () => _month = DateTime(_month.year, _month.month - 1))),
          Center(
              child: Text('${Desk.monthNames[_month.month - 1]} ${_month.year}',
                  style: Desk.title(15, Colors.white))),
          IconButton(
              tooltip: 'Keyingi oy',
              icon: const Icon(Icons.chevron_right),
              onPressed: _isCurrent
                  ? null
                  : () => setState(
                      () => _month = DateTime(_month.year, _month.month + 1))),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(salariesProvider(_key).future),
        child: data.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(children: [
            Padding(
                padding: const EdgeInsets.all(24),
                child: Text(apiErrorMessage(e)))
          ]),
          data: (rows) {
            final net = rows.fold<double>(0, (s, r) => s + r.net);
            final paid = rows.fold<double>(0, (s, r) => s + r.paid);
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                      color: Desk.night,
                      borderRadius: BorderRadius.circular(18)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Jami hisoblangan',
                            style: TextStyle(color: Colors.white70)),
                        Text(money(net), style: Desk.title(26, Colors.white)),
                        const SizedBox(height: 8),
                        Text(
                            'To‘langan: ${money(paid)} · Qoldiq: ${money(net - paid)}',
                            style: const TextStyle(color: Colors.white70)),
                      ]),
                ),
                const SizedBox(height: 12),
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('Bu oy uchun oylik hisoblanmagan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Desk.muted)),
                  ),
                for (final r in rows)
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Desk.line)),
                    child: ListTile(
                      onTap: () => _open(r),
                      title: Text(r.userName,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(r.isPaid
                          ? 'To‘langan'
                          : 'Qoldiq: ${money(r.remaining)}'),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(money(r.net), style: Desk.title(15)),
                          Icon(
                              r.isPaid
                                  ? Icons.check_circle
                                  : Icons.schedule_rounded,
                              size: 16,
                              color: r.isPaid ? Desk.green : Desk.muted),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _open(SalaryRow r) async {
    final paid = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Desk.paper,
      builder: (_) => _SalarySheet(row: r),
    );
    if (paid == true) ref.invalidate(salariesProvider(_key));
  }
}

class _SalarySheet extends ConsumerStatefulWidget {
  const _SalarySheet({required this.row});
  final SalaryRow row;

  @override
  ConsumerState<_SalarySheet> createState() => _SalarySheetState();
}

class _SalarySheetState extends ConsumerState<_SalarySheet> {
  late final _amount = TextEditingController(
      text: widget.row.remaining > 0
          ? widget.row.remaining.round().toString()
          : '');
  final _comment = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final amount = double.tryParse(_amount.text.replaceAll(' ', ''));
    if (amount == null || amount <= 0) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(hrRepositoryProvider)
          .pay(widget.row.id, amount, _comment.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${money(amount)} to‘lov yozildi')));
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.row;
    Widget line(String k, double v, {Color? color}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Expanded(child: Text(k, style: const TextStyle(color: Desk.muted))),
            Text(money(v),
                style: TextStyle(fontWeight: FontWeight.w700, color: color)),
          ]),
        );
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(r.userName, style: Desk.title(20)),
          Text('Ishlagan kunlari: ${r.workedDays}/${r.totalDays}',
              style: const TextStyle(color: Desk.muted)),
          const SizedBox(height: 12),
          line('Asosiy', r.base),
          line('Bonus', r.bonus, color: Desk.green),
          line('Jarima', -r.fine, color: const Color(0xffb42318)),
          const Divider(),
          line('Jami', r.net),
          line('To‘langan', r.paid),
          line('Qoldiq', r.remaining),
          if (r.remaining > 0.01) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                  labelText: 'To‘lov summasi (so‘m)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _comment,
              decoration: const InputDecoration(
                  labelText: 'Izoh (ixtiyoriy)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: Desk.green,
                  minimumSize: const Size.fromHeight(50)),
              onPressed: _saving ? null : _pay,
              icon: const Icon(Icons.payments_outlined),
              label: Text(_saving ? 'Yozilmoqda…' : 'Oylik berish'),
            ),
          ],
        ],
      ),
    );
  }
}
