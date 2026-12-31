import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../utils/cycle_stats.dart';

/// Playful, soft-3D animated centerpiece orb representing the active cycle phase.
///
/// Built purely with layered radial shading, specular highlights, ground shadow,
/// and orbiting particles via [CustomPainter] — 60fps offline with zero assets.
class Phase3DOrb extends StatefulWidget {
  const Phase3DOrb({
    super.key,
    required this.phase,
    this.size = 154,
  });

  final CyclePhase phase;
  final double size;

  @override
  State<Phase3DOrb> createState() => _Phase3DOrbState();
}

class _Phase3DOrbState extends State<Phase3DOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _Phase3DOrbPainter(
              phase: widget.phase,
              t: _controller.value,
            ),
          );
        },
      ),
    );
  }
}

class _Phase3DOrbPainter extends CustomPainter {
  const _Phase3DOrbPainter({required this.phase, required this.t});

  final CyclePhase phase;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final angle = t * 2 * math.pi;
    final bob = math.sin(angle) * 6.0;
    final pulse = 1.0 + math.sin(angle * 2) * 0.03;

    final cx = size.width / 2;
    final cy = size.height * 0.45 + bob;
    final baseRadius = size.shortestSide * 0.31 * pulse;

    final (
      Color lightColor,
      Color midColor,
      Color deepColor,
      Color haloColor,
      Color sparkColor,
    ) = switch (phase) {
      CyclePhase.menstrual => (
          const Color(0xFFFFB4C2),
          const Color(0xFFD95B78),
          const Color(0xFF8B2640),
          const Color(0x38D95B78),
          const Color(0xFFFFE4EA),
        ),
      CyclePhase.follicular => (
          const Color(0xFFFFDEC2),
          const Color(0xFFF29C6B),
          const Color(0xFFC25C36),
          const Color(0x35F29C6B),
          const Color(0xFFFFF4E6),
        ),
      CyclePhase.fertile || CyclePhase.ovulation => (
          const Color(0xFFC9F2E8),
          const Color(0xFF4CA896),
          const Color(0xFF216459),
          const Color(0x3D4CA896),
          const Color(0xFFFFF8D6),
        ),
      CyclePhase.luteal => (
          const Color(0xFFE7D9F2),
          const Color(0xFF9B79B0),
          const Color(0xFF563D69),
          const Color(0x389B79B0),
          const Color(0xFFFFF4D6),
        ),
      CyclePhase.unknown => (
          const Color(0xFFFFD6DF),
          const Color(0xFFE47B92),
          const Color(0xFF9C3E55),
          const Color(0x32E47B92),
          const Color(0xFFFFF2F5),
        ),
    };

    // Soft ambient floor shadow that breathes inversely with bobbing height.
    final shadowScale = 1.0 - (bob / 48.0);
    final shadowRect = Rect.fromCenter(
      center: Offset(cx, size.height * 0.87),
      width: size.width * 0.44 * shadowScale,
      height: size.height * 0.095 * shadowScale,
    );
    canvas.drawOval(
      shadowRect,
      Paint()
        ..color = deepColor.withValues(alpha: 0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Soft glowing aura halo behind the 3D object.
    canvas.drawCircle(
      Offset(cx, cy),
      baseRadius * 1.42,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[haloColor, haloColor.withValues(alpha: 0.0)],
        ).createShader(
          Rect.fromCircle(center: Offset(cx, cy), radius: baseRadius * 1.42),
        ),
    );

    // Fertile / ovulation gets an expanding gentle pearl ripple ring.
    if (phase == CyclePhase.fertile || phase == CyclePhase.ovulation) {
      final ripple = baseRadius * (1.16 + ((t * 1.0) % 1.0) * 0.42);
      final rippleAlpha = (1.0 - ((t * 1.0) % 1.0)) * 0.45;
      canvas.drawCircle(
        Offset(cx, cy),
        ripple,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = midColor.withValues(alpha: rippleAlpha),
      );
    }

    // Back orbiting 3D micro-beads.
    _drawOrbitBeads(
      canvas,
      Offset(cx, cy),
      baseRadius * 1.28,
      angle,
      sparkColor,
      midColor,
      frontOnly: false,
    );

    // Main 3D sculpted form.
    if (phase == CyclePhase.menstrual) {
      _draw3DDroplet(canvas, cx, cy, baseRadius, lightColor, midColor, deepColor);
    } else if (phase == CyclePhase.fertile || phase == CyclePhase.ovulation) {
      _draw3DLotusPearl(canvas, cx, cy, baseRadius, lightColor, midColor, deepColor, angle);
    } else {
      _draw3DSphere(canvas, cx, cy, baseRadius, lightColor, midColor, deepColor);
      if (phase == CyclePhase.luteal) {
        _drawMiniMoon(canvas, cx + baseRadius * 0.28, cy - baseRadius * 0.25, baseRadius * 0.34);
      } else if (phase == CyclePhase.follicular) {
        _drawMiniSprout(canvas, cx, cy - baseRadius * 0.94, baseRadius * 0.42, angle);
      }
    }

    // Comforting friendly minimalist face for playful warmth.
    _drawCuteFace(canvas, cx, cy + baseRadius * 0.14, baseRadius, phase);

    // Front orbiting 3D micro-beads.
    _drawOrbitBeads(
      canvas,
      Offset(cx, cy),
      baseRadius * 1.28,
      angle,
      sparkColor,
      midColor,
      frontOnly: true,
    );
  }

  void _draw3DSphere(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    Color light,
    Color mid,
    Color deep,
  ) {
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.38, -0.45),
        radius: 1.05,
        colors: <Color>[light, mid, deep],
        stops: const <double>[0.0, 0.56, 1.0],
      ).createShader(rect);
    canvas.drawCircle(Offset(cx, cy), r, bodyPaint);

    // Glossy specular catchlight.
    canvas.save();
    canvas.translate(cx - r * 0.34, cy - r * 0.36);
    canvas.rotate(-0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 0.44, height: r * 0.24),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();

    // Subtle rim light at bottom-right.
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.88),
      0.35,
      1.3,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.08
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.2),
    );
  }

  void _draw3DDroplet(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    Color light,
    Color mid,
    Color deep,
  ) {
    final path = Path()
      ..moveTo(cx, cy - r * 1.24)
      ..cubicTo(
        cx + r * 0.52,
        cy - r * 0.52,
        cx + r * 1.08,
        cy - r * 0.06,
        cx + r * 1.0,
        cy + r * 0.42,
      )
      ..cubicTo(
        cx + r * 0.92,
        cy + r * 0.96,
        cx + r * 0.48,
        cy + r * 1.12,
        cx,
        cy + r * 1.12,
      )
      ..cubicTo(
        cx - r * 0.48,
        cy + r * 1.12,
        cx - r * 0.92,
        cy + r * 0.96,
        cx - r * 1.0,
        cy + r * 0.42,
      )
      ..cubicTo(
        cx - r * 1.08,
        cy - r * 0.06,
        cx - r * 0.52,
        cy - r * 0.52,
        cx,
        cy - r * 1.24,
      )
      ..close();

    final rect = Rect.fromCenter(center: Offset(cx, cy), width: r * 2.2, height: r * 2.4);
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.3),
          radius: 1.08,
          colors: <Color>[light, mid, deep],
          stops: const <double>[0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.translate(cx - r * 0.34, cy - r * 0.12);
    canvas.rotate(-0.42);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 0.24, height: r * 0.54),
      Paint()..color = Colors.white.withValues(alpha: 0.52),
    );
    canvas.restore();
  }

  void _draw3DLotusPearl(
    Canvas canvas,
    double cx,
    double cy,
    double r,
    Color light,
    Color mid,
    Color deep,
    double angle,
  ) {
    // Rotating sculpted translucent petals behind the pearl core.
    const petalCount = 6;
    for (var i = 0; i < petalCount; i++) {
      final a = angle * 0.35 + i * (2 * math.pi / petalCount);
      final px = cx + math.cos(a) * r * 0.62;
      final py = cy + math.sin(a) * r * 0.62;
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(a + math.pi / 2);
      final petalRect = Rect.fromCenter(center: Offset.zero, width: r * 0.72, height: r * 1.0);
      canvas.drawOval(
        petalRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Colors.white.withValues(alpha: 0.85),
              mid.withValues(alpha: 0.45),
            ],
          ).createShader(petalRect),
      );
      canvas.restore();
    }
    _draw3DSphere(canvas, cx, cy, r * 0.86, light, mid, deep);
  }

  void _drawMiniMoon(Canvas canvas, double mx, double my, double r) {
    canvas.save();
    final outer = Path()..addOval(Rect.fromCircle(center: Offset(mx, my), radius: r));
    final cutout = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(mx + r * 0.42, my - r * 0.25),
          radius: r * 0.86,
        ),
      );
    final crescent = Path.combine(PathOperation.difference, outer, cutout);
    canvas.drawPath(
      crescent,
      Paint()..color = const Color(0xFFFFF1C2),
    );
    canvas.restore();
  }

  void _drawMiniSprout(Canvas canvas, double sx, double sy, double len, double angle) {
    final sway = math.sin(angle * 2) * 0.08;
    canvas.save();
    canvas.translate(sx, sy);
    canvas.rotate(sway);
    final stemPaint = Paint()
      ..color = const Color(0xFF4F8E6E)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, Offset(0, -len * 0.7), stemPaint);

    final leafPaint = Paint()..color = const Color(0xFF7EC8A2);
    canvas.save();
    canvas.translate(-len * 0.34, -len * 0.78);
    canvas.rotate(-0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: len * 0.65, height: len * 0.36),
      leafPaint,
    );
    canvas.restore();
    canvas.save();
    canvas.translate(len * 0.34, -len * 0.78);
    canvas.rotate(0.55);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: len * 0.65, height: len * 0.36),
      Paint()..color = const Color(0xFF5FB288),
    );
    canvas.restore();
    canvas.restore();
  }

  void _drawCuteFace(Canvas canvas, double cx, double cy, double r, CyclePhase phase) {
    final eyePaint = Paint()
      ..color = const Color(0xFF2D1E22).withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final cheekPaint = Paint()
      ..color = const Color(0xFFFF9EB2).withValues(alpha: 0.45);

    final eyeOffsetX = r * 0.27;
    final eyeY = cy - r * 0.06;

    // Tiny rosy cheeks.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - eyeOffsetX * 1.35, eyeY + r * 0.14), width: r * 0.22, height: r * 0.12),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + eyeOffsetX * 1.35, eyeY + r * 0.14), width: r * 0.22, height: r * 0.12),
      cheekPaint,
    );

    if (phase == CyclePhase.menstrual || phase == CyclePhase.luteal) {
      // Cozy closed resting eyes.
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx - eyeOffsetX, eyeY), radius: r * 0.1),
        0.15,
        math.pi - 0.3,
        false,
        eyePaint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(cx + eyeOffsetX, eyeY), radius: r * 0.1),
        0.15,
        math.pi - 0.3,
        false,
        eyePaint,
      );
    } else {
      // Happy bright eyes.
      final dotPaint = Paint()..color = const Color(0xFF2D1E22).withValues(alpha: 0.78);
      canvas.drawCircle(Offset(cx - eyeOffsetX, eyeY), r * 0.075, dotPaint);
      canvas.drawCircle(Offset(cx + eyeOffsetX, eyeY), r * 0.075, dotPaint);
      canvas.drawCircle(Offset(cx - eyeOffsetX - r * 0.02, eyeY - r * 0.02), r * 0.025, Paint()..color = Colors.white);
      canvas.drawCircle(Offset(cx + eyeOffsetX - r * 0.02, eyeY - r * 0.02), r * 0.025, Paint()..color = Colors.white);
    }

    // Gentle smile.
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, eyeY + r * 0.1), width: r * 0.28, height: r * 0.2),
      0.2,
      math.pi - 0.4,
      false,
      eyePaint,
    );
  }

  void _drawOrbitBeads(
    Canvas canvas,
    Offset center,
    double orbitR,
    double angle,
    Color spark,
    Color tint, {
    required bool frontOnly,
  }) {
    const specs = <(double offset, double tilt, double size)>[
      (0.0, 0.35, 6.5),
      (2.2, 0.35, 4.5),
      (4.1, 0.35, 5.2),
    ];

    for (final (offset, tilt, beadSize) in specs) {
      final a = angle + offset;
      final z = math.sin(a);
      if (frontOnly && z < 0) continue;
      if (!frontOnly && z >= 0) continue;

      final x = center.dx + math.cos(a) * orbitR;
      final y = center.dy + math.sin(a) * orbitR * tilt;
      final scale = 0.78 + (z + 1) * 0.22;
      final r = beadSize * scale;

      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.35),
            colors: <Color>[Colors.white, spark, tint.withValues(alpha: 0.85)],
          ).createShader(Rect.fromCircle(center: Offset(x, y), radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Phase3DOrbPainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.phase != phase;
  }
}

/// Compact glossy 3D animated badge used on Care & Wellness cards.
class Care3DBadge extends StatelessWidget {
  const Care3DBadge({
    super.key,
    required this.icon,
    required this.lightColor,
    required this.deepColor,
    this.size = 46,
  });

  final IconData icon;
  final Color lightColor;
  final Color deepColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 1.0,
          colors: <Color>[lightColor, deepColor],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: deepColor.withValues(alpha: 0.28),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: size * 0.14,
            left: size * 0.22,
            child: Container(
              width: size * 0.28,
              height: size * 0.14,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          Icon(icon, color: Colors.white, size: size * 0.48),
        ],
      ),
    );
  }
}
