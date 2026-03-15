import 'dart:math';
import 'package:flutter/material.dart';

class GlyphPainter extends CustomPainter {
  final String glyph;
  final List<List<Offset>> strokes;
  final List<Offset> currentStroke;
  final double strokeWidthPx;
  final bool showGuides;

  GlyphPainter({
    required this.glyph,
    required this.strokes,
    required this.currentStroke,
    required this.strokeWidthPx,
    required this.showGuides,
  });

  // ── Guide positions (normalized) ─────────────────────────────────────────
  static const _capY      = 0.20;
  static const _xHeightY  = 0.40;
  static const _baselineY = 0.70;

  // ── Colors ───────────────────────────────────────────────────────────────
  static const _dotColor      = Color(0x22C4B5FD);   // very soft purple
  static const _capColor      = Color(0xFF34D399);   // green
  static const _xColor        = Color(0xFFFBBF24);   // amber
  static const _baselineColor = Color(0xFF818CF8);   // indigo

  @override
  void paint(Canvas canvas, Size size) {
    _drawBackground(canvas, size);
    _drawDotGrid(canvas, size);
    if (showGuides) _drawGuides(canvas, size);
    _drawReferenceGlyph(canvas, size);
    _drawStrokes(canvas, size);
  }

  // ── Background ────────────────────────────────────────────────────────────

  void _drawBackground(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white,
    );
  }

  // ── Dot grid ─────────────────────────────────────────────────────────────

  void _drawDotGrid(Canvas canvas, Size size) {
    const spacing = 22.0;
    const radius  = 1.1;
    final paint   = Paint()..color = _dotColor;

    for (double x = spacing; x < size.width; x += spacing) {
      for (double y = spacing; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  // ── Guide lines ───────────────────────────────────────────────────────────

  void _drawGuides(Canvas canvas, Size size) {
    _drawDashedLine(
      canvas, size,
      y: size.height * _capY,
      color: _capColor,
      label: 'cap',
    );
    _drawDashedLine(
      canvas, size,
      y: size.height * _xHeightY,
      color: _xColor,
      label: 'x',
    );
    // Baseline: solid ve biraz daha belirgin
    _drawSolidLine(
      canvas, size,
      y: size.height * _baselineY,
      color: _baselineColor,
      label: 'baseline',
    );
  }

  void _drawDashedLine(
    Canvas canvas,
    Size size, {
    required double y,
    required Color color,
    required String label,
  }) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.40)
      ..strokeWidth = 1.0;

    const dashW = 7.0;
    const gap   = 5.0;
    double x    = 0;

    while (x < size.width) {
      canvas.drawLine(Offset(x, y), Offset(min(x + dashW, size.width), y), paint);
      x += dashW + gap;
    }

    _drawLabel(canvas, size, label: label, y: y, color: color);
  }

  void _drawSolidLine(
    Canvas canvas,
    Size size, {
    required double y,
    required Color color,
    required String label,
  }) {
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width, y),
      Paint()
        ..color = color.withValues(alpha: 0.55)
        ..strokeWidth = 1.2,
    );
    _drawLabel(canvas, size, label: label, y: y, color: color);
  }

  void _drawLabel(
    Canvas canvas,
    Size size, {
    required String label,
    required double y,
    required Color color,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color.withValues(alpha: 0.70),
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, Offset(size.width - tp.width - 6, y - tp.height - 2));
  }

  // ── Reference glyph ──────────────────────────────────────────────────────

  void _drawReferenceGlyph(Canvas canvas, Size size) {
    final tp = TextPainter(
      text: TextSpan(
        text: glyph,
        style: TextStyle(
          fontSize: 100,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF7C3AED).withValues(alpha: 0.07),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final padding = size.shortestSide * 0.08;
    final scaleX  = (size.width  - padding * 2) / tp.width;
    final scaleY  = (size.height - padding * 2) / tp.height;
    final scale   = scaleX < scaleY ? scaleX : scaleY;
    final dx      = (size.width  - tp.width  * scale) / 2;
    final dy      = (size.height - tp.height * scale) / 2;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale);
    tp.paint(canvas, Offset.zero);
    canvas.restore();
  }

  // ── User strokes ──────────────────────────────────────────────────────────

  void _drawStrokes(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1E1B4B)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidthPx;

    Offset denorm(Offset p) => Offset(p.dx * size.width, p.dy * size.height);

    void draw(List<Offset> s) {
      for (int i = 0; i < s.length - 1; i++) {
        canvas.drawLine(denorm(s[i]), denorm(s[i + 1]), paint);
      }
    }

    for (final s in strokes) {
      draw(s);
    }
    if (currentStroke.length >= 2) draw(currentStroke);
  }

  @override
  bool shouldRepaint(covariant GlyphPainter old) => true;
}
