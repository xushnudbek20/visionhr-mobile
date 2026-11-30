import 'package:flutter/material.dart';

abstract final class Desk {
  static const ink = Color(0xff16292c);
  static const muted = Color(0xff4d6062);
  static const paper = Color(0xfffcfaf7);
  static const line = Color(0xffd5dcd8);
  static const peach = Color(0xffffe5cb);
  static const mint = Color(0xffc4eddb);
  static const green = Color(0xff165e4a);
  static const night = Color(0xff2f3556);
  static const lavender = Color(0xffe5e6f7);
  static const monthNames = [
    'Yanvar',
    'Fevral',
    'Mart',
    'Aprel',
    'May',
    'Iyun',
    'Iyul',
    'Avgust',
    'Sentabr',
    'Oktabr',
    'Noyabr',
    'Dekabr'
  ];
  static const weekdays = [
    'Dushanba',
    'Seshanba',
    'Chorshanba',
    'Payshanba',
    'Juma',
    'Shanba',
    'Yakshanba'
  ];

  static String date(DateTime d) =>
      '${d.day} ${monthNames[d.month - 1].toLowerCase()}';
  static String weekdayDate(DateTime d) =>
      '${weekdays[d.weekday - 1]}, ${date(d)}';

  static TextStyle title(double size, [Color color = ink]) => TextStyle(
        fontFamily: 'DeskManrope',
        fontWeight: FontWeight.w800,
        color: color,
        fontSize: size,
        height: 1.12,
        letterSpacing: -size * .037,
      );
}

class DeskButton extends StatelessWidget {
  const DeskButton(this.label,
      {super.key,
      required this.icon,
      required this.onPressed,
      this.busy = false,
      this.light = false});
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final fg = light ? Desk.ink : Colors.white;
    return FilledButton(
      onPressed: busy ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: light ? Desk.lavender : Desk.ink,
        foregroundColor: fg,
        disabledBackgroundColor: Desk.muted,
        disabledForegroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 54),
        padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
      child: Row(children: [
        if (busy)
          const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2))
        else
          Icon(icon, size: 20),
        const SizedBox(width: 10),
        Expanded(
            child: Text(label,
                style: const TextStyle(
                    fontFamily: 'DeskManrope',
                    fontWeight: FontWeight.w800,
                    fontSize: 15))),
        if (!busy) const Icon(Icons.arrow_forward_rounded, size: 20),
      ]),
    );
  }
}
