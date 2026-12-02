import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/core/network/api_error.dart';
import 'package:hr_mobile/features/manage/hr_repository.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

/// Direktor / HR: vakansiyalar ro'yxati va yangi vakansiya. Nomzodlar
/// rezyumeni kompaniyaning nomzodlar Telegram boti orqali yuboradi.
class VacanciesScreen extends ConsumerWidget {
  const VacanciesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(vacanciesProvider);
    return Scaffold(
      backgroundColor: Desk.paper,
      appBar: AppBar(
        backgroundColor: Desk.night,
        foregroundColor: Colors.white,
        title: Text('Vakansiyalar', style: Desk.title(18, Colors.white)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Desk.green,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Vakansiya'),
        onPressed: () async {
          final ok = await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => const AddVacancyScreen()));
          if (ok == true) ref.invalidate(vacanciesProvider);
        },
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(vacanciesProvider.future),
        child: list.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(children: [
            Padding(
                padding: const EdgeInsets.all(24),
                child: Text(apiErrorMessage(e)))
          ]),
          data: (rows) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              const Text(
                  'Faol vakansiyalar nomzodlar botida ko‘rinadi. Nomzodlar rezyumesini veb-paneldagi “Nomzodlar” bo‘limida ko‘rasiz.',
                  style: TextStyle(color: Desk.muted)),
              const SizedBox(height: 12),
              if (rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Hali vakansiya yo‘q.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Desk.muted)),
                ),
              for (final v in rows)
                Card(
                  elevation: 0,
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Desk.line)),
                  child: SwitchListTile(
                    value: v.isActive,
                    activeThumbColor: Desk.green,
                    title: Text(v.name,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text([
                      v.isActive ? 'Faol' : 'Yopiq',
                      '${v.questions} ta savol',
                    ].join(' · ')),
                    onChanged: (on) async {
                      try {
                        await ref
                            .read(hrRepositoryProvider)
                            .setVacancyActive(v.id, on);
                        ref.invalidate(vacanciesProvider);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(apiErrorMessage(e))));
                        }
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class AddVacancyScreen extends ConsumerStatefulWidget {
  const AddVacancyScreen({super.key});

  @override
  ConsumerState<AddVacancyScreen> createState() => _AddVacancyState();
}

class _AddVacancyState extends ConsumerState<AddVacancyScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final List<TextEditingController> _questions = [
    TextEditingController(text: 'Ism-familiyangiz'),
    TextEditingController(text: 'Telefon raqamingiz'),
    TextEditingController(text: 'Yoshingiz'),
    TextEditingController(text: 'Ish tajribangiz'),
  ];
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _desc, ..._questions]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(hrRepositoryProvider).createVacancy(
        name: _name.text,
        description: _desc.text,
        questions: [for (final c in _questions) c.text],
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
    const border = OutlineInputBorder();
    return Scaffold(
      backgroundColor: Desk.paper,
      appBar: AppBar(
        backgroundColor: Desk.night,
        foregroundColor: Colors.white,
        title: Text('Yangi vakansiya', style: Desk.title(18, Colors.white)),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                  labelText: 'Lavozim nomi',
                  hintText: 'masalan: Kassir',
                  border: border),
              validator: (v) =>
                  (v ?? '').trim().length < 2 ? 'Nomini kiriting' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              maxLines: 4,
              decoration: const InputDecoration(
                  labelText: 'Tavsif (maosh, ish vaqti, talablar)',
                  border: border),
            ),
            const SizedBox(height: 20),
            Text('Nomzodga beriladigan savollar', style: Desk.title(16)),
            const SizedBox(height: 8),
            for (var i = 0; i < _questions.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextFormField(
                  controller: _questions[i],
                  decoration: InputDecoration(
                    labelText: '${i + 1}-savol',
                    border: border,
                    suffixIcon: IconButton(
                      tooltip: 'O‘chirish',
                      icon: const Icon(Icons.close),
                      onPressed: () =>
                          setState(() => _questions.removeAt(i).dispose()),
                    ),
                  ),
                ),
              ),
            TextButton.icon(
              onPressed: () =>
                  setState(() => _questions.add(TextEditingController())),
              icon: const Icon(Icons.add),
              label: const Text('Savol qo‘shish'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                  backgroundColor: Desk.green,
                  minimumSize: const Size.fromHeight(52)),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label:
                  Text(_saving ? 'Saqlanmoqda…' : 'Vakansiyani e’lon qilish'),
            ),
          ],
        ),
      ),
    );
  }
}
