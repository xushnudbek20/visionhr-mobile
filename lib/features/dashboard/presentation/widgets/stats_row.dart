import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hr_mobile/core/constants/app_colors.dart';

class StatsRow extends StatelessWidget {
  const StatsRow({super.key, this.firstIn, this.lastOut});

  final String? firstIn;
  final String? lastOut;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
            child: _statCard(
          icon: Icons.south_west_rounded,
          label: 'Birinchi kelish',
          value: firstIn ?? '--:--',
          dark: true,
        )),
        const SizedBox(width: 12),
        Expanded(
            child: _statCard(
          icon: Icons.north_east_rounded,
          label: 'Oxirgi ketish',
          value: lastOut ?? '--:--',
          dark: false,
        )),
      ],
    );
  }

  Widget _statCard(
      {required IconData icon,
      required String label,
      required String value,
      required bool dark}) {
    final foreground = dark ? Colors.white : AppColors.onSurface;
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: dark ? AppColors.heroGradient : null,
        color: dark ? null : Colors.white,
        borderRadius: BorderRadius.circular(21),
        border: dark ? null : Border.all(color: const Color(0xFFE7ECF6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: dark
                  ? Colors.white.withValues(alpha: 0.17)
                  : AppColors.error.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon,
                size: 18, color: dark ? Colors.white : AppColors.error),
          ),
          const SizedBox(height: 13),
          Text(label,
              maxLines: 2,
              style: TextStyle(
                  color: dark ? Colors.white70 : AppColors.secondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 5),
          Text(value,
              style: GoogleFonts.manrope(
                  color: foreground,
                  fontSize: 25,
                  fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
