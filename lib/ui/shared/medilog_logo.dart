import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/constants.dart';

/// The MediLog mark: a mint rounded square with a capsule and a check badge.
/// Drawn in code, so it needs no image asset and scales cleanly. The same
/// geometry is used for the launcher icon (assets/branding/).
class MediLogMark extends StatelessWidget {
  const MediLogMark({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'MediLog logo',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _LogoPainter()),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    const mint = MintColors.light;

    // Background tile.
    final tile = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, s, s),
      Radius.circular(s * 0.26),
    );
    canvas.drawRRect(
      tile,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [mint.accentDecor, mint.accentStrong],
        ).createShader(Rect.fromLTWH(0, 0, s, s)),
    );

    // Capsule, rotated -45 degrees; left half solid, right half translucent.
    canvas.save();
    canvas.translate(s * 0.5, s * 0.5);
    canvas.rotate(-math.pi / 4);
    final capsule = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * 0.56, height: s * 0.24),
      Radius.circular(s * 0.12),
    );
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(-s, -s, 0, s));
    canvas.drawRRect(capsule, Paint()..color = Colors.white);
    canvas.restore();
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, -s, s, s));
    canvas.drawRRect(capsule, Paint()..color = Colors.white.withValues(alpha: 0.55));
    canvas.restore();
    canvas.restore();

    // Check badge, bottom right.
    canvas.drawCircle(Offset(s * 0.74, s * 0.74), s * 0.16, Paint()..color = Colors.white);
    final check = Path()
      ..moveTo(s * 0.67, s * 0.745)
      ..lineTo(s * 0.72, s * 0.795)
      ..lineTo(s * 0.80, s * 0.70);
    canvas.drawPath(
      check,
      Paint()
        ..color = mint.accentStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.04
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Logo + word mark for app bars.
class MediLogTitle extends StatelessWidget {
  const MediLogTitle({super.key, this.subtitle});

  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const MediLogMark(size: 34),
        const SizedBox(width: Space.m),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                kAppName,
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: theme.textTheme.labelMedium?.copyWith(color: context.mint.secondaryReadable),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
