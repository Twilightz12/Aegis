import 'package:flutter/material.dart';
import '../theme/aegis_theme.dart';

/// A 3x3 draw-to-connect pattern pad (like Android's unlock pattern).
/// Reports the ordered list of dot indices (0–8) when the gesture ends.
///
/// [silent] suppresses all selection feedback (colour changes) so it can be
/// used as a covert activation surface that gives no indication of success.
class PatternLock extends StatefulWidget {
  final ValueChanged<List<int>> onComplete;
  final double size;
  final bool silent;

  const PatternLock({
    super.key,
    required this.onComplete,
    this.size = 300,
    this.silent = false,
  });

  @override
  State<PatternLock> createState() => _PatternLockState();
}

class _PatternLockState extends State<PatternLock> {
  final List<int> _selected = [];
  Offset? _current;

  List<Offset> _dotCenters(double s) {
    final pad = s * 0.12;
    final step = (s - pad * 2) / 2;
    return List.generate(9, (i) {
      final r = i ~/ 3, c = i % 3;
      return Offset(pad + c * step, pad + r * step);
    });
  }

  void _handle(Offset local, double s) {
    final centers = _dotCenters(s);
    final hitRadius = s * 0.11;
    for (var i = 0; i < 9; i++) {
      if (_selected.contains(i)) continue;
      if ((local - centers[i]).distance < hitRadius) {
        setState(() => _selected.add(i));
        break;
      }
    }
    setState(() => _current = local);
  }

  void _end() {
    final result = List<int>.from(_selected);
    widget.onComplete(result);
    setState(() {
      _selected.clear();
      _current = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return GestureDetector(
      onPanStart: (d) => _handle(d.localPosition, s),
      onPanUpdate: (d) => _handle(d.localPosition, s),
      onPanEnd: (_) => _end(),
      child: SizedBox(
        width: s,
        height: s,
        child: CustomPaint(
          painter: _PatternPainter(
            centers: _dotCenters(s),
            selected: _selected,
            current: _current,
            silent: widget.silent,
          ),
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  final List<Offset> centers;
  final List<int> selected;
  final Offset? current;
  final bool silent;

  _PatternPainter({
    required this.centers,
    required this.selected,
    required this.current,
    required this.silent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..style = PaintingStyle.fill
      ..color = AegisColors.muted.withValues(alpha: 0.5);
    final activeColor =
        silent ? AegisColors.muted.withValues(alpha: 0.5) : AegisColors.accent;

    // connecting lines
    if (!silent && selected.length > 1) {
      final line = Paint()
        ..color = activeColor
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < selected.length - 1; i++) {
        canvas.drawLine(centers[selected[i]], centers[selected[i + 1]], line);
      }
      if (current != null) {
        canvas.drawLine(centers[selected.last], current!, line);
      }
    }

    // dots
    for (var i = 0; i < centers.length; i++) {
      final sel = selected.contains(i);
      canvas.drawCircle(centers[i], size.width * 0.018,
          base..color = AegisColors.muted.withValues(alpha: 0.45));
      if (sel && !silent) {
        canvas.drawCircle(centers[i], size.width * 0.05,
            Paint()..color = activeColor.withValues(alpha: 0.25));
        canvas.drawCircle(
            centers[i], size.width * 0.022, Paint()..color = activeColor);
      } else {
        canvas.drawCircle(
            centers[i],
            size.width * 0.05,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = AegisColors.stroke);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PatternPainter old) =>
      old.selected.length != selected.length || old.current != current;
}
