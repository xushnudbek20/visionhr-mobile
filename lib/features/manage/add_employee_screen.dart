import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/core/network/api_error.dart';
import 'package:hr_mobile/features/manage/manage_repository.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

/// Direktor / HR yangi xodim qo'shadi. Xodim shu login va parol bilan
/// mobil ilovaga kirib davomat qiladi.
class AddEmployeeScreen extends ConsumerStatefulWidget {
  const AddEmployeeScreen({super.key});

  @override
  ConsumerState<AddEmployeeScreen> createState() => _AddEmployeeScreenState();
}

class _AddEmployeeScreenState extends ConsumerState<AddEmployeeScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController(text: '+998 ');
  final _login = TextEditingController();
  final _password = TextEditingController(text: _generatePassword());
  final Set<int> _locations = {};
  int? _scheduleId;
  int? _positionId;
  bool _saving = false;

  static String _generatePassword() {
    const chars = 'abcdefghjkmnpqrstuvwxyz23456789';
    final r = Random.secure();
    return List.generate(8, (_) => chars[r.nextInt(chars.length)]).join();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _login, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(manageRepositoryProvider).addEmployee(
            name: _name.text.trim(),
            phone: _phone.text.trim(),
            login: _login.text.trim(),
            password: _password.text,
            locationIds: _locations.toList(),
            scheduleId: _scheduleId,
            positionId: _positionId,
          );
      if (!mounted) return;
      setState(() => _saving = false);
      await _showCredentials();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(apiErrorMessage(e)),
          backgroundColor: const Color(0xffb42318)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _showCredentials() {
    final text = 'VisionHR ilovasiga kirish:\n'
        'Login: ${_login.text.trim()}\n'
        'Parol: ${_password.text}';
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xodim qo‘shildi'),
        content: Text(
            '$text\n\nShu ma’lumotlarni xodimga yuboring. U ilovaga kirib, birinchi davomatda yuzini tasdiqlaydi.'),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: text));
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('Nusxa olindi')));
            },
            child: const Text('Nusxa olish'),
          ),
          FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Tayyor')),
        ],
      ),
    );
  }

  InputDecoration _dec(String label, {String? hint, Widget? suffix}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Desk.line)),
      );

  @override
  Widget build(BuildContext context) {
    final options = ref.watch(employeeFormOptionsProvider);
    return Scaffold(
      backgroundColor: Desk.paper,
      appBar: AppBar(
        backgroundColor: Desk.night,
        foregroundColor: Colors.white,
        title: Text('Yangi xodim', style: Desk.title(18, Colors.white)),
      ),
      body: options.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
            child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(apiErrorMessage(e)))),
        data: (o) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
            children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: _dec('Ism-familiya'),
                validator: (v) => (v ?? '').trim().length < 2
                    ? 'Ism-familiyani kiriting'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: _dec('Telefon'),
                validator: (v) =>
                    (v ?? '').replaceAll(RegExp(r'\D'), '').length < 9
                        ? 'Telefon raqamini kiriting'
                        : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _login,
                autocorrect: false,
                decoration: _dec('Login', hint: 'masalan: aziz_k'),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.length < 3) return 'Kamida 3 ta belgi';
                  if (!RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(s)) {
                    return 'Faqat lotin harflari, raqam, _ . -';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _password,
                autocorrect: false,
                decoration: _dec('Parol',
                    suffix: IconButton(
                        tooltip: 'Yangi parol',
                        icon: const Icon(Icons.refresh),
                        onPressed: () => setState(
                            () => _password.text = _generatePassword()))),
                validator: (v) =>
                    (v ?? '').length < 6 ? 'Kamida 6 ta belgi' : null,
              ),
              const SizedBox(height: 20),
              Text('Filial', style: Desk.title(16)),
              const SizedBox(height: 4),
              if (o.locations.isEmpty)
                const Text(
                    'Hali filial yo‘q. Avval veb-paneldan filial qo‘shing.',
                    style: TextStyle(color: Desk.muted))
              else
                Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final l in o.locations)
                    FilterChip(
                      label: Text(l.name),
                      selected: _locations.contains(l.id),
                      onSelected: (s) => setState(() =>
                          s ? _locations.add(l.id) : _locations.remove(l.id)),
                    ),
                ]),
              const SizedBox(height: 16),
              if (o.schedules.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  initialValue: _scheduleId,
                  isExpanded: true,
                  decoration: _dec('Ish jadvali'),
                  items: [
                    for (final s in o.schedules)
                      DropdownMenuItem(value: s.id, child: Text(s.name)),
                  ],
                  onChanged: (v) => setState(() => _scheduleId = v),
                ),
                const SizedBox(height: 12),
              ],
              if (o.positions.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  initialValue: _positionId,
                  isExpanded: true,
                  decoration: _dec('Lavozim'),
                  items: [
                    for (final p in o.positions)
                      DropdownMenuItem(value: p.id, child: Text(p.name)),
                  ],
                  onChanged: (v) => setState(() => _positionId = v),
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: Desk.green,
                    minimumSize: const Size.fromHeight(52)),
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check),
                label: Text(_saving ? 'Saqlanmoqda…' : 'Xodimni qo‘shish'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
