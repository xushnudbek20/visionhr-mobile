import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/core/network/api_error.dart';
import 'package:hr_mobile/features/finance/my_salary.dart' show money;
import 'package:hr_mobile/features/manage/hr_repository.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

const _red = Color(0xffb42318);

/// Direktor / HR: oxirgi bonus va jarimalar, yangisini qo'shish.
class FineBonusScreen extends ConsumerWidget {
  const FineBonusScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentFineBonusesProvider);
    return Scaffold(
      backgroundColor: Desk.paper,
      appBar: AppBar(
        backgroundColor: Desk.night,
        foregroundColor: Colors.white,
        title: Text('Bonus va jarimalar', style: Desk.title(18, Colors.white)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Desk.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Qo‘shish'),
        onPressed: () async {
          final ok = await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => const AddFineBonusScreen()));
          if (ok == true) ref.invalidate(recentFineBonusesProvider);
        },
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(recentFineBonusesProvider.future),
        child: recent.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(children: [
            Padding(
                padding: const EdgeInsets.all(24),
                child: Text(apiErrorMessage(e)))
          ]),
          data: (rows) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Hali bonus yoki jarima yozilmagan.',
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
                    leading: CircleAvatar(
                      backgroundColor:
                          r.isBonus ? Desk.mint : const Color(0xffffe4e4),
                      foregroundColor: r.isBonus ? Desk.green : _red,
                      child: Icon(r.isBonus
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded),
                    ),
                    title: Text(r.userName,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text([
                      if (r.date != null) Desk.date(r.date!),
                      if (r.category != null) r.category!,
                      if (r.reason != null && r.reason!.isNotEmpty) r.reason!,
                    ].join(' · ')),
                    trailing: Text('${r.isBonus ? '+' : '−'}${money(r.amount)}',
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: r.isBonus ? Desk.green : _red)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AddFineBonusScreen extends ConsumerStatefulWidget {
  const AddFineBonusScreen({super.key});

  @override
  ConsumerState<AddFineBonusScreen> createState() => _AddFineBonusState();
}

class _AddFineBonusState extends ConsumerState<AddFineBonusScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _reason = TextEditingController();
  bool _isBonus = true;
  int? _userId;
  int? _typeId;
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _newType() async {
    final c = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yangi toifa'),
        content: TextField(
            controller: c,
            autofocus: true,
            decoration:
                const InputDecoration(hintText: 'masalan: KPI, Kechikish')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Bekor')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text),
              child: const Text('Qo‘shish')),
        ],
      ),
    );
    if (name == null || name.trim().isEmpty) return;
    try {
      final t = await ref.read(hrRepositoryProvider).createFineBonusType(name);
      ref.invalidate(fineBonusTypesProvider);
      setState(() => _typeId = t.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
      }
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(hrRepositoryProvider).addFineBonus(
            userId: _userId!,
            typeId: _typeId!,
            isBonus: _isBonus,
            amount: double.parse(_amount.text),
            date: _date,
            reason: _reason.text,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(apiErrorMessage(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = ref.watch(employeesProvider);
    final types = ref.watch(fineBonusTypesProvider);
    const border = OutlineInputBorder();

    return Scaffold(
      backgroundColor: Desk.paper,
      appBar: AppBar(
        backgroundColor: Desk.night,
        foregroundColor: Colors.white,
        title: Text(_isBonus ? 'Bonus berish' : 'Jarima yozish',
            style: Desk.title(18, Colors.white)),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                    value: true,
                    label: Text('Bonus'),
                    icon: Icon(Icons.trending_up_rounded)),
                ButtonSegment(
                    value: false,
                    label: Text('Jarima'),
                    icon: Icon(Icons.trending_down_rounded)),
              ],
              selected: {_isBonus},
              onSelectionChanged: (s) => setState(() => _isBonus = s.first),
            ),
            const SizedBox(height: 16),
            users.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(apiErrorMessage(e)),
              data: (list) => DropdownButtonFormField<int>(
                initialValue: _userId,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Xodim', border: border),
                items: [
                  for (final u in list)
                    DropdownMenuItem(value: u.id, child: Text(u.name)),
                ],
                validator: (v) => v == null ? 'Xodimni tanlang' : null,
                onChanged: (v) => setState(() => _userId = v),
              ),
            ),
            const SizedBox(height: 12),
            types.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text(apiErrorMessage(e)),
              data: (list) => Row(children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue:
                        list.any((t) => t.id == _typeId) ? _typeId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Toifa', border: border),
                    items: [
                      for (final t in list)
                        DropdownMenuItem(value: t.id, child: Text(t.name)),
                    ],
                    validator: (v) => v == null ? 'Toifani tanlang' : null,
                    onChanged: (v) {
                      final t = list.firstWhere((t) => t.id == v);
                      setState(() {
                        _typeId = v;
                        if (_amount.text.isEmpty && t.defaultAmount > 0) {
                          _amount.text = t.defaultAmount.round().toString();
                        }
                      });
                    },
                  ),
                ),
                IconButton(
                    tooltip: 'Yangi toifa',
                    onPressed: _newType,
                    icon: const Icon(Icons.add_circle_outline)),
              ]),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                  labelText: 'Summa (so‘m)', border: border),
              validator: (v) =>
                  (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Summani kiriting' : null,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: Text('Sana: ${Desk.date(_date)} ${_date.year}'),
              trailing: const Icon(Icons.edit_calendar_outlined),
              onTap: () async {
                final d = await showDatePicker(
                    context: context,
                    initialDate: _date,
                    firstDate: DateTime(DateTime.now().year - 1),
                    lastDate: DateTime.now().add(const Duration(days: 31)));
                if (d != null) setState(() => _date = d);
              },
            ),
            const SizedBox(height: 4),
            TextFormField(
              controller: _reason,
              maxLines: 2,
              decoration: const InputDecoration(
                  labelText: 'Sabab (ixtiyoriy)', border: border),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: _isBonus ? Desk.green : _red,
                  minimumSize: const Size.fromHeight(52)),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(_saving
                  ? 'Saqlanmoqda…'
                  : _isBonus
                      ? 'Bonusni saqlash'
                      : 'Jarimani saqlash'),
            ),
          ],
        ),
      ),
    );
  }
}
