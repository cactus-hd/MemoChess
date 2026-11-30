import 'package:flutter/material.dart';

/// High-contrast green action used by the Game Review flow.
/// Its restrained gradient and pressed ripple match the board-review controls.
class ReviewPrimaryButton extends StatelessWidget {
  const ReviewPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 62,
    this.fontSize = 20,
    this.trailingIcon,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final double fontSize;
  final IconData? trailingIcon;

  static const _radius = 16.0;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(_radius),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(_radius),
          child: Ink(
            width: double.infinity,
            height: height,
            decoration: BoxDecoration(
              gradient: enabled
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF91C94D), Color(0xFF70AA3E)],
                    )
                  : null,
              color: enabled ? null : const Color(0xFF536B42),
              borderRadius: BorderRadius.circular(_radius),
              border: Border.all(
                color: enabled
                    ? const Color(0xFFA2D66B)
                    : const Color(0xFF617653),
                width: 1,
              ),
              boxShadow: enabled
                  ? const [
                      BoxShadow(
                        color: Color(0x55000000),
                        blurRadius: 7,
                        offset: Offset(0, 3),
                      ),
                      BoxShadow(
                        color: Color(0x337FAF4F),
                        blurRadius: 13,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.25,
                    shadows: const [
                      Shadow(
                        color: Color(0x33000000),
                        blurRadius: 2,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 7),
                  Icon(trailingIcon, color: Colors.white, size: fontSize + 1),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
