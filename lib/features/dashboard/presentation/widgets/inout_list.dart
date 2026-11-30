import 'package:flutter/material.dart';
import 'package:hr_mobile/shared/theme/desk.dart';
import 'package:hr_mobile/features/dashboard/models/inout_model.dart';
import 'package:intl/intl.dart';

class InOutList extends StatelessWidget {
  const InOutList(
      {super.key,
      required this.logs,
      this.title = 'Bugungi qaydlar',
      this.emptyMessage = 'Bugun hali qayd yo‘q.'});

  final List<InOutModel> logs;
  final String title;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(title, style: Desk.title(19)),
      const SizedBox(height: 9),
      if (logs.isEmpty)
        Text(emptyMessage, style: const TextStyle(color: Desk.muted))
      else
        for (final log in logs) _activityCard(context, log),
    ]);
  }

  Widget _activityCard(BuildContext context, InOutModel log) {
    final date = DateTime.tryParse(log.createdAt)?.toLocal();
    final time = date == null ? '—' : DateFormat('HH:mm').format(date);
    final isIn = log.type == 'in';
    final photo = log.photo;
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(children: [
          CircleAvatar(
              radius: 17,
              backgroundColor: isIn ? Desk.mint : Desk.lavender,
              child: Icon(
                  isIn ? Icons.south_west_rounded : Icons.north_east_rounded,
                  color: Desk.ink,
                  size: 17)),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(isIn ? 'Ishga kirish' : 'Ishdan chiqish',
                    style: Desk.title(14)),
                if (log.comment?.isNotEmpty == true)
                  Text(log.comment!,
                      style: const TextStyle(fontSize: 12, color: Desk.muted)),
              ])),
          if (photo != null && photo.isNotEmpty)
            IconButton(
                tooltip: 'Qayd suratini ochish',
                onPressed: () => _showPhotoDialog(context, photo),
                icon: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(_photoUrl(photo),
                        width: 28,
                        height: 28,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.image_outlined, size: 19)))),
          const SizedBox(width: 6),
          Text(time, style: Desk.title(16)),
        ]));
  }

  void _showPhotoDialog(BuildContext context, String photo) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: SizedBox(
          height: MediaQuery.sizeOf(dialogContext).height * 0.7,
          child: Column(children: [
            Expanded(
                child: InteractiveViewer(
              child: Image.network(_photoUrl(photo), fit: BoxFit.contain),
            )),
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Yopish')),
          ]),
        ),
      ),
    );
  }

  String _photoUrl(String photo) => photo.startsWith('https://')
      ? photo
      : 'https://api.visionhr.uz/storage/${photo.replaceFirst(RegExp(r'^/?storage/'), '')}';
}
