import 'package:flutter/material.dart';

/// Web'dagi `VisionBrand` logotipi bilan bir xil: "Vision" so'zi + to'q
/// yashil "HR" belgisi.
class VisionBrand extends StatelessWidget {
  const VisionBrand({super.key, this.size = 22, this.color});

  /// "Vision" so'zining shrift o'lchami.
  final double size;

  /// "Vision" so'zi rangi (qorong'i fonda och rang beriladi).
  final Color? color;

  static const badge = Color(0xff173b34);

  @override
  Widget build(BuildContext context) {
    final word = TextStyle(
      fontFamily: 'DeskManrope',
      fontWeight: FontWeight.w800,
      fontSize: size,
      height: 1,
      letterSpacing: -size * .05,
      color: color ?? badge,
    );
    return Semantics(
      label: 'VisionHR',
      child: ExcludeSemantics(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('Vision', style: word),
          SizedBox(width: size * .16),
          Container(
            padding: EdgeInsets.fromLTRB(
                size * .13, size * .06, size * .13, size * .08),
            decoration: BoxDecoration(
              color: badge,
              borderRadius: BorderRadius.circular(size * .11),
            ),
            child: Text('HR',
                style: word.copyWith(
                    color: Colors.white,
                    fontSize: size * .75,
                    height: 1.2,
                    letterSpacing: -size * .019)),
          ),
        ]),
      ),
    );
  }
}
