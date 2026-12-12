import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../shell/brand_mark.dart';

/// Independent Kiko motion: the native tile crossfades into an elastic K,
/// then settles with a soft halo and the wordmark. No upstream whale path.
class KikoLaunchArt extends StatelessWidget {
  const KikoLaunchArt({super.key, required this.progress, required this.cover, required this.dark, this.initialIcon});

  static const duration = Duration(milliseconds: 1800);
  static const markKey = ValueKey('kiko-launch-mark');
  static const wordKey = ValueKey('kiko-launch-word');

  final Animation<double> progress;
  final Rect cover;
  final bool dark;
  final Widget? initialIcon;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? const Color(0xffafc9ff) : const Color(0xff425b91);
    final side = math.min(cover.shortestSide, 144.0);
    return AnimatedBuilder(
      animation: progress,
      builder: (context, _) {
        final t = progress.value.clamp(0.0, 1.0).toDouble();
        final blend = Curves.easeInOut.transform((t / 0.22).clamp(0.0, 1.0).toDouble());
        final settle = Curves.easeOutCubic.transform((t / 0.72).clamp(0.0, 1.0).toDouble());
        final bounce = math.sin(t * math.pi * 4) * math.pow(1 - t, 2).toDouble() * 0.13;
        final word = Curves.easeOut.transform(((t - 0.38) / 0.45).clamp(0.0, 1.0).toDouble());
        final centre = cover.center.translate(0, -18 * settle);
        return Stack(
          fit: StackFit.expand,
          children: [
            if (initialIcon != null && blend < 1) Opacity(opacity: 1 - blend, child: initialIcon!),
            Positioned(
              left: centre.dx - side,
              top: centre.dy - side,
              width: side * 2,
              height: side * 2,
              child: Opacity(
                opacity: blend,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [ink.withValues(alpha: 0.19 * (1 - 0.5 * settle)), ink.withValues(alpha: 0)],
                    ),
                  ),
                  child: Center(
                    child: Transform.scale(
                      scaleX: 1 - bounce,
                      scaleY: 1 + bounce,
                      child: BrandMark(key: markKey, size: side * (0.76 - 0.12 * settle), color: ink),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: centre.dy + side * 0.43,
              left: 0,
              right: 0,
              child: Opacity(
                opacity: word,
                child: Text('Kiko', key: wordKey, textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w600, letterSpacing: 2, color: ink)),
              ),
            ),
          ],
        );
      },
    );
  }
}
