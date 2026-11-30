import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

Future<void> showPermissionGuideDialog(
    BuildContext context, String permission) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Row(children: [
        const Icon(Icons.gpp_bad, color: Colors.red),
        const SizedBox(width: 8),
        Expanded(child: Text('$permission ruxsati bloklangan')),
      ]),
      content: const Text(
        'Ruxsatni qurilma sozlamalarida yoqing.\n'
        'Android: Sozlamalar → Ilovalar → Vision HR → Ruxsatlar\n'
        'iOS: Sozlamalar → Vision HR → Ruxsat berish',
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Yopish')),
        TextButton(
          onPressed: () async {
            Navigator.pop(dialogContext);
            await openAppSettings();
          },
          child: const Text('Sozlamalarga o‘tish'),
        ),
      ],
    ),
  );
}
