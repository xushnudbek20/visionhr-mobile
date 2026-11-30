import 'package:flutter/material.dart';
import 'package:hr_mobile/shared/theme/desk.dart';
import 'package:hr_mobile/features/auth/models/user_model.dart';

class UserCard extends StatelessWidget {
  const UserCard({super.key, required this.user, this.details});

  final UserModel user;
  final Map<String, dynamic>? details;

  @override
  Widget build(BuildContext context) {
    final locations = details?['locations'];
    final firstLocation =
        locations is List && locations.isNotEmpty ? locations.first : null;
    final location = details?['location'];
    final locationName =
        ((firstLocation is Map ? firstLocation['name'] : null) ??
                (location is Map ? location['name'] : null) ??
                'Filial biriktirilmagan')
            .toString();
    final schedule =
        details?['employee_schedule'] ?? details?['employeeSchedule'];
    final startTime =
        schedule is Map ? schedule['start_time']?.toString() : null;
    final endTime = schedule is Map ? schedule['end_time']?.toString() : null;
    final timeStr = startTime != null &&
            endTime != null &&
            startTime.length >= 5 &&
            endTime.length >= 5
        ? '${startTime.substring(0, 5)} — ${endTime.substring(0, 5)}'
        : '—';
    final photo = user.photoUrl;
    final photoUrl = photo == null
        ? null
        : photo.startsWith('https://')
            ? photo
            : 'https://api.visionhr.uz/storage/${photo.replaceFirst(RegExp(r'^/?storage/'), '')}';

    final initials = user.name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first)
        .join()
        .toUpperCase();
    return Row(children: [
      CircleAvatar(
          radius: 21,
          backgroundColor: const Color(0xffe5ece6),
          foregroundImage: photoUrl == null ? null : NetworkImage(photoUrl),
          child: Text(initials, style: Desk.title(14))),
      const SizedBox(width: 11),
      Expanded(
          flex: 3,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user.name, style: Desk.title(16)),
            Text(
                [
                  if (user.role?.displayName?.isNotEmpty == true)
                    user.role!.displayName!,
                  locationName
                ].join(' · '),
                style: const TextStyle(color: Desk.muted, fontSize: 12)),
          ])),
      const SizedBox(width: 8),
      Flexible(
          flex: 2,
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const Text('Ish grafigi',
                style: TextStyle(color: Desk.muted, fontSize: 11)),
            Text(timeStr, textAlign: TextAlign.end, style: Desk.title(13)),
          ])),
    ]);
  }
}
