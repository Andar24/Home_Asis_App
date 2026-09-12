import 'package:flutter/material.dart';

class AppLogoMark extends StatelessWidget {
  final double size;
  const AppLogoMark({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final badgeSize = size * 0.36;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.primary,
                  Color.lerp(scheme.primary, Colors.black, 0.28)!,
                ],
              ),
              borderRadius: BorderRadius.circular(size * 0.28),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.35),
                  blurRadius: size * 0.25,
                  offset: Offset(0, size * 0.10),
                ),
              ],
            ),
            child: Icon(Icons.home_rounded, color: Colors.white, size: size * 0.56),
          ),
          Positioned(
            right: -badgeSize * 0.12,
            bottom: -badgeSize * 0.12,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: const Color(0xFFFFA726),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: size * 0.035),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(Icons.handyman_rounded, color: Colors.white, size: badgeSize * 0.56),
            ),
          ),
        ],
      ),
    );
  }
}

class AppWordmark extends StatelessWidget {
  final double fontSize;
  final Color primaryTextColor;
  final Color accentTextColor;
  const AppWordmark({
    super.key,
    this.fontSize = 26,
    this.primaryTextColor = Colors.white,
    this.accentTextColor = const Color(0xFFFFA726),
  });

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w800, letterSpacing: 0.2),
        children: [
          TextSpan(text: 'Home', style: TextStyle(color: primaryTextColor)),
          TextSpan(text: '_Asis', style: TextStyle(color: accentTextColor)),
        ],
      ),
    );
  }
}

class AppLogoLockupVertical extends StatelessWidget {
  final double markSize;
  const AppLogoLockupVertical({super.key, this.markSize = 100});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppLogoMark(size: markSize),
        const SizedBox(height: 18),
        AppWordmark(fontSize: markSize * 0.30),
      ],
    );
  }
}
