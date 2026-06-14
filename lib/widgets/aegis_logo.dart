import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../theme/aegis_theme.dart';

/// Full-screen brand hero. If the real logo image is present (which already
/// contains the shield + "AEGIS" + tagline + border), it shows JUST that image
/// — no duplicated text. If the image isn't bundled yet, it falls back to the
/// painted shield + wordmark + tagline so the screen never looks empty.
class AegisHero extends StatelessWidget {
  final double size;
  const AegisHero({super.key, this.size = 280});

  static Future<bool>? _exists;
  static Future<bool> _checkAsset() async {
    try {
      await rootBundle.load('assets/images/aegis_logo.png');
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    _exists ??= _checkAsset();
    return FutureBuilder<bool>(
      future: _exists,
      builder: (context, snap) {
        if (snap.data == true) {
          return Image.asset('assets/images/aegis_logo.png',
              width: size, height: size, fit: BoxFit.contain);
        }
        // Fallback while the real logo file isn't added yet.
        return AegisLockup(logoSize: size * 0.46);
      },
    );
  }
}

/// Aegis brand mark. Prefers the supplied logo image at
/// `assets/images/aegis_logo.png`; if it isn't present yet, falls back to a
/// cleanly painted line-art shield so the UI always looks intentional.
class AegisLogo extends StatelessWidget {
  final double size;
  const AegisLogo({super.key, this.size = 96});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/aegis_logo.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => _PaintedShield(size: size),
    );
  }
}

/// Logo + spaced wordmark + tagline, as on the splash/onboarding hero.
class AegisLockup extends StatelessWidget {
  final double logoSize;
  final bool showTagline;
  const AegisLockup({super.key, this.logoSize = 110, this.showTagline = true});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AegisLogo(size: logoSize),
        const SizedBox(height: 22),
        const Text("A E G I S", style: AegisTheme.wordmark),
        if (showTagline) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _line(),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text("BEYOND THE VISIBLE", style: AegisTheme.tagline),
              ),
              _line(),
            ],
          ),
        ],
      ],
    );
  }

  Widget _line() => Container(width: 26, height: 1, color: AegisColors.stroke);
}

class _PaintedShield extends StatelessWidget {
  final double size;
  const _PaintedShield({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ShieldPainter()),
    );
  }
}

class _ShieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = AegisColors.platinum;

    // Outer shield outline.
    final shield = Path()
      ..moveTo(w * 0.5, h * 0.06)
      ..lineTo(w * 0.9, h * 0.2)
      ..lineTo(w * 0.9, h * 0.5)
      ..cubicTo(w * 0.9, h * 0.78, w * 0.72, h * 0.9, w * 0.5, h * 0.96)
      ..cubicTo(w * 0.28, h * 0.9, w * 0.1, h * 0.78, w * 0.1, h * 0.5)
      ..lineTo(w * 0.1, h * 0.2)
      ..close();
    canvas.drawPath(shield, stroke);

    // Inner monogram — an interlocking "A/W" formed by lines.
    final mono = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.018
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = AegisColors.platinum;

    final m = Path()
      // left diagonal up to apex
      ..moveTo(w * 0.3, h * 0.72)
      ..lineTo(w * 0.5, h * 0.3)
      ..lineTo(w * 0.7, h * 0.72)
      // inner V
      ..moveTo(w * 0.4, h * 0.72)
      ..lineTo(w * 0.5, h * 0.5)
      ..lineTo(w * 0.6, h * 0.72);
    canvas.drawPath(m, mono);

    // subtle crossbar
    canvas.drawLine(Offset(w * 0.37, h * 0.58), Offset(w * 0.63, h * 0.58),
        mono..strokeWidth = w * 0.012);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
