import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hr_mobile/core/network/api_error.dart';
import 'package:hr_mobile/features/auth/presentation/login_provider.dart';
import 'package:hr_mobile/features/day_off/day_off_repository.dart';
import 'package:hr_mobile/shared/theme/desk.dart';

/// Dam olish so'rovlari: xodim o'zi uchun so'raydi; ruxsati bor
/// foydalanuvchiga (direktor/HR) "Ko'rib chiqish" bo'limi ham ko'rinadi.
class DayOffScreen extends ConsumerWidget {
  const DayOffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canReview = ref.watch(
        authProvider.select((a) => a.user?.canReviewDayOffRequests ?? false));
    final appBar = AppBar(
      backgroundColor: Desk.night,
      foregroundColor: Colors.white,
      titleSpacing: 0,
      title: Text('Dam olish so‘rovlari', style: Desk.title(18, Colors.white)),
      bottom: canReview
          ? const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Color(0xffc4c9f0),
              indicatorColor: Desk.mint,
              tabs: [Tab(text: 'Mening'), Tab(text: 'Ko‘rib chiqish')])
          : null,
    );
    if (!canReview) {
      return Scaffold(
          backgroundColor: Desk.paper,
          appBar: appBar,
          body: const _MyRequests());
    }
    return DefaultTabController(
        length: 2,
        child: Scaffold(
            backgroundColor: Desk.paper,
            appBar: appBar,
            body: const TabBarView(children: [_MyRequests(), _ReviewList()])));
  }
}

String _fmt(DateTime d) => '${Desk.weekdayDate(d)} ${d.year}';

void _toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));

class _StatusChip extends StatelessWidget {
  const _StatusChip(this.item);
  final DayOffRequest item;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (item.status) {
      'approved' => (Desk.mint, Desk.green),
      'rejected' => (const Color(0xffffdcd6), const Color(0xff9c2b19)),
      'pending' => (Desk.peach, const Color(0xff7a4a12)),
      _ => (Desk.lavender, Desk.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(item.statusLabel,
          style: TextStyle(
              color: fg, fontWeight: FontWeight.w700, fontSize: 12)),
    );
  }
}

// ── Xodim: o'z so'rovlari ──────────────────────────────────────────
class _MyRequests extends ConsumerStatefulWidget {
  const _MyRequests();

  @override
  ConsumerState<_MyRequests> createState() => _MyRequestsState();
}

class _MyRequestsState extends ConsumerState<_MyRequests> {
  int? _cancelling;

  Future<void> _create() async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Desk.paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const _CreateSheet(),
    );
    if (created == true && mounted) {
      ref.invalidate(myDayOffRequestsProvider);
      _toast(context, 'So‘rov yuborildi. Javob shu yerda ko‘rinadi');
    }
  }

  Future<void> _cancel(DayOffRequest item) async {
    setState(() => _cancelling = item.id);
    try {
      await ref.read(dayOffRepositoryProvider).cancel(item.id);
      ref.invalidate(myDayOffRequestsProvider);
      if (mounted) _toast(context, 'So‘rov bekor qilindi');
    } catch (e) {
      if (mounted) _toast(context, apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _cancelling = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(myDayOffRequestsProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(myDayOffRequestsProvider.future),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          DeskButton('Dam olish so‘rash',
              icon: Icons.beach_access_outlined, onPressed: _create),
          const SizedBox(height: 8),
          const Text(
              'Kamida ${DayOffRepository.minAdvanceDays} kun oldin so‘rang. '
              'HR tasdiqlasa, kun jadvalingizda dam olish bo‘ladi.',
              style: TextStyle(color: Desk.muted, fontSize: 13)),
          const SizedBox(height: 22),
          Text('Mening so‘rovlarim', style: Desk.title(18)),
          const SizedBox(height: 10),
          ...result.when(
            loading: () => [
              const Padding(
                  padding: EdgeInsets.all(28),
                  child: Center(child: CircularProgressIndicator()))
            ],
            error: (e, _) => [
              Text(apiErrorMessage(e),
                  style: const TextStyle(color: Desk.muted))
            ],
            data: (items) => items.isEmpty
                ? [
                    const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Text('Hali so‘rov yubormagansiz',
                            style: TextStyle(color: Desk.muted)))
                  ]
                : [
                    for (final item in items)
                      Card(
                        elevation: 0,
                        color: Colors.white,
                        margin: const EdgeInsets.only(bottom: 10),
                        shape: RoundedRectangleBorder(
                            side: const BorderSide(color: Desk.line),
                            borderRadius: BorderRadius.circular(16)),
                        child: ListTile(
                          title: Text(_fmt(item.date),
                              style: Desk.title(15)),
                          subtitle: item.note == null && item.reviewerName == null
                              ? null
                              : Text(
                                  [
                                    if (item.note != null) item.note!,
                                    if (!item.isPending &&
                                        item.reviewerName != null)
                                      item.reviewerName!,
                                  ].join(' · '),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis),
                          trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _StatusChip(item),
                                if (item.isPending)
                                  _cancelling == item.id
                                      ? const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: SizedBox.square(
                                              dimension: 18,
                                              child:
                                                  CircularProgressIndicator(
                                                      strokeWidth: 2)))
                                      : IconButton(
                                          tooltip: 'Bekor qilish',
                                          icon: const Icon(Icons.close),
                                          onPressed: () => _cancel(item)),
                              ]),
                        ),
                      )
                  ],
          ),
        ],
      ),
    );
  }
}

class _CreateSheet extends ConsumerStatefulWidget {
  const _CreateSheet();

  @override
  ConsumerState<_CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends ConsumerState<_CreateSheet> {
  late final DateTime _first = DateUtils.dateOnly(DateTime.now())
      .add(const Duration(days: DayOffRepository.minAdvanceDays));
  late DateTime _date = _first;
  final _note = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: _first,
      lastDate: _first.add(const Duration(days: 365)),
      helpText: 'Dam olish kuni',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(dayOffRepositoryProvider).create(_date, _note.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) setState(() => _error = apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 22, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Dam olish so‘rovi', style: Desk.title(22)),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : _pick,
            icon: const Icon(Icons.event_outlined),
            label: Text(_fmt(_date)),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                alignment: Alignment.centerLeft,
                foregroundColor: Desk.ink,
                side: const BorderSide(color: Desk.line),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14))),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLength: 500,
            maxLines: 3,
            minLines: 2,
            decoration: InputDecoration(
              labelText: 'Sabab (ixtiyoriy)',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: Color(0xff9c2b19))),
            const SizedBox(height: 10),
          ],
          DeskButton('Yuborish',
              icon: Icons.send_outlined, busy: _busy, onPressed: _submit),
        ],
      ),
    );
  }
}

// ── HR: kutilayotgan so'rovlar ─────────────────────────────────────
class _ReviewList extends ConsumerStatefulWidget {
  const _ReviewList();

  @override
  ConsumerState<_ReviewList> createState() => _ReviewListState();
}

class _ReviewListState extends ConsumerState<_ReviewList> {
  int? _busy;

  Future<void> _review(DayOffRequest item, bool approve) async {
    setState(() => _busy = item.id);
    try {
      await ref.read(dayOffRepositoryProvider).review(item.id, approve: approve);
      ref.invalidate(reviewDayOffRequestsProvider);
      if (mounted) {
        _toast(context,
            '${item.userName ?? 'Xodim'}: ${approve ? 'tasdiqlandi' : 'rad etildi'}');
      }
    } catch (e) {
      if (mounted) _toast(context, apiErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(reviewDayOffRequestsProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(reviewDayOffRequestsProvider.future),
      child: result.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(children: [
          Padding(
              padding: const EdgeInsets.all(24),
              child: Text(apiErrorMessage(e)))
        ]),
        data: (items) => items.isEmpty
            ? ListView(children: const [
                Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                        child: Text('Kutilayotgan so‘rov yo‘q',
                            style: TextStyle(color: Desk.muted))))
              ])
            : ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final item = items[i];
                  final busy = _busy == item.id;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Desk.line),
                        borderRadius: BorderRadius.circular(16)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.userName ?? '—', style: Desk.title(16)),
                          if (item.positionName != null)
                            Text(item.positionName!,
                                style: const TextStyle(
                                    color: Desk.muted, fontSize: 12)),
                          const SizedBox(height: 6),
                          Text(_fmt(item.date),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          if (item.note != null) ...[
                            const SizedBox(height: 4),
                            Text(item.note!,
                                style: const TextStyle(color: Desk.muted)),
                          ],
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(
                                child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                        backgroundColor: Desk.green),
                                    onPressed: _busy != null
                                        ? null
                                        : () => _review(item, true),
                                    icon: busy
                                        ? const SizedBox.square(
                                            dimension: 16,
                                            child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2))
                                        : const Icon(Icons.check),
                                    label: const Text('Tasdiqlash'))),
                            const SizedBox(width: 10),
                            Expanded(
                                child: OutlinedButton.icon(
                                    onPressed: _busy != null
                                        ? null
                                        : () => _review(item, false),
                                    icon: const Icon(Icons.close),
                                    label: const Text('Rad etish'))),
                          ]),
                        ]),
                  );
                },
              ),
      ),
    );
  }
}
