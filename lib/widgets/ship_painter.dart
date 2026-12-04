import 'dart:math';

import 'package:flutter/rendering.dart';

import '../app_theme.dart';

/// Desenha um navio visto de cima, ocupando todas as suas casas.
///
/// O desenho é feito na horizontal, com a proa à direita. Na vertical, o
/// canvas é girado 90° e a proa aponta para baixo. [type] segue a ordem de
/// `fleetTypes`: porta-aviões, cruzador, submarino e bote.
class ShipPainter extends CustomPainter {
  const ShipPainter({
    required this.type,
    required this.size,
    required this.horizontal,
    this.sunk = false,
  });

  final int type;
  final int size;
  final bool horizontal;
  final bool sunk;

  // Paleta: aço em navio inteiro, ferrugem em navio afundado.
  Color get _hullLight => sunk ? const Color(0xFFA2453A) : Sea.deck;
  Color get _hull => sunk ? Sea.wreck : Sea.hull;
  Color get _hullDark => sunk ? const Color(0xFF4A1612) : Sea.hullDark;
  Color get _detail => sunk ? const Color(0xFFD08A7E) : Sea.foam;

  @override
  void paint(Canvas canvas, Size box) {
    canvas.save();
    // L = comprimento (sentido da proa), W = largura de uma casa.
    double length = box.width, width = box.height;
    if (!horizontal) {
      canvas.translate(box.width, 0);
      canvas.rotate(pi / 2);
      length = box.height;
      width = box.width;
    }
    switch (type) {
      case 0:
        _carrier(canvas, length, width);
      case 1:
        _cruiser(canvas, length, width);
      case 2:
        _submarine(canvas, length, width);
      default:
        _boat(canvas, length, width);
    }
    if (sunk) _cracks(canvas, length, width);
    canvas.restore();
  }

  Paint _fill(double top, double bottom) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_hullLight, _hull, _hullDark],
      stops: const [0, 0.55, 1],
    ).createShader(Rect.fromLTRB(0, top, 1, bottom));

  Paint get _outline => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.2
    ..color = _hullDark;

  /// Casco com popa reta arredondada e proa em ponta.
  Path _hullPath(double l, double w, double margin, {double bow = 0.9}) {
    final top = margin, bottom = w - margin, mid = w / 2;
    final stern = w * 0.14;
    final bowStart = l - w * bow;
    return Path()
      ..moveTo(stern + w * 0.08, top)
      ..lineTo(bowStart, top)
      ..quadraticBezierTo(l - w * 0.25, top, l - w * 0.08, mid)
      ..quadraticBezierTo(l - w * 0.25, bottom, bowStart, bottom)
      ..lineTo(stern + w * 0.08, bottom)
      ..quadraticBezierTo(stern, bottom, stern, mid)
      ..quadraticBezierTo(stern, top, stern + w * 0.08, top)
      ..close();
  }

  void _shadow(Canvas canvas, Path path) =>
      canvas.drawShadow(path, const Color(0xFF000000), 3, false);

  void _turret(Canvas canvas, Offset center, double r, {required bool fore}) {
    final barrel = Paint()
      ..color = _hullDark
      ..strokeWidth = r * 0.45
      ..strokeCap = StrokeCap.round;
    final dir = fore ? 1.0 : -1.0;
    for (final dy in [-r * 0.35, r * 0.35]) {
      canvas.drawLine(
        center.translate(0, dy),
        center.translate(dir * r * 2.1, dy),
        barrel,
      );
    }
    canvas.drawCircle(center, r, Paint()..color = _hull);
    canvas.drawCircle(center, r, _outline);
  }

  void _carrier(Canvas canvas, double l, double w) {
    final m = w * 0.1;
    final hull = _hullPath(l, w, m, bow: 0.7);
    _shadow(canvas, hull);
    canvas.drawPath(hull, _fill(m, w - m));
    canvas.drawPath(hull, _outline);

    // Convés de voo.
    final deck = RRect.fromLTRBR(
      w * 0.28,
      m + w * 0.08,
      l - w * 0.55,
      w - m - w * 0.08,
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(deck, Paint()..color = _hullDark.withValues(alpha: 0.85));

    // Faixa central tracejada da pista.
    final dash = Paint()
      ..color = _detail.withValues(alpha: 0.9)
      ..strokeWidth = max(1, w * 0.04);
    final y = w * 0.56;
    for (var x = deck.left + w * 0.12; x < deck.right - w * 0.1; x += w * 0.3) {
      canvas.drawLine(Offset(x, y), Offset(x + w * 0.15, y), dash);
    }
    // Pista em ângulo, típica de porta-aviões.
    canvas.drawLine(
      Offset(deck.left + w * 0.15, deck.bottom - w * 0.06),
      Offset(deck.left + w * 1.3, deck.top + w * 0.1),
      dash..color = _detail.withValues(alpha: 0.45),
    );

    // Ilha (torre de comando) na borda de cima.
    final island = RRect.fromLTRBR(
      l * 0.58,
      m - w * 0.02,
      l * 0.58 + w * 0.55,
      m + w * 0.2,
      Radius.circular(w * 0.04),
    );
    canvas.drawRRect(island, Paint()..color = _hullLight);
    canvas.drawRRect(island, _outline);

    // Aviões estacionados.
    _plane(canvas, Offset(l * 0.34, w * 0.36), w * 0.28);
    _plane(canvas, Offset(l * 0.47, w * 0.36), w * 0.28);
  }

  void _plane(Canvas canvas, Offset c, double s) {
    final paint = Paint()..color = _detail.withValues(alpha: 0.85);
    final body = Path()
      ..moveTo(c.dx + s * 0.5, c.dy)
      ..lineTo(c.dx - s * 0.5, c.dy - s * 0.08)
      ..lineTo(c.dx - s * 0.5, c.dy + s * 0.08)
      ..close()
      // Asas.
      ..moveTo(c.dx + s * 0.1, c.dy)
      ..lineTo(c.dx - s * 0.15, c.dy - s * 0.5)
      ..lineTo(c.dx - s * 0.25, c.dy - s * 0.5)
      ..lineTo(c.dx - s * 0.1, c.dy)
      ..lineTo(c.dx - s * 0.25, c.dy + s * 0.5)
      ..lineTo(c.dx - s * 0.15, c.dy + s * 0.5)
      ..close();
    canvas.drawPath(body, paint);
  }

  void _cruiser(Canvas canvas, double l, double w) {
    final m = w * 0.16;
    final hull = _hullPath(l, w, m);
    _shadow(canvas, hull);
    canvas.drawPath(hull, _fill(m, w - m));
    canvas.drawPath(hull, _outline);

    // Linha do convés.
    final deckLine = Paint()
      ..color = _hullDark.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(w * 0.3, w / 2),
      Offset(l - w * 0.45, w / 2),
      deckLine,
    );

    // Superestrutura com ponte e chaminé.
    final bridge = RRect.fromLTRBR(
      l * 0.4,
      w * 0.32,
      l * 0.62,
      w * 0.68,
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(bridge, Paint()..color = _hullLight);
    canvas.drawRRect(bridge, _outline);
    canvas.drawCircle(
      Offset(l * 0.46, w / 2),
      w * 0.1,
      Paint()..color = _hullDark,
    );
    final windows = Paint()..color = _detail;
    canvas.drawRect(
      Rect.fromLTWH(l * 0.58, w * 0.4, w * 0.06, w * 0.2),
      windows,
    );

    // Canhões na proa e na popa.
    _turret(canvas, Offset(l * 0.76, w / 2), w * 0.13, fore: true);
    _turret(canvas, Offset(l * 0.25, w / 2), w * 0.13, fore: false);
  }

  void _submarine(Canvas canvas, double l, double w) {
    final m = w * 0.24;
    final top = m, bottom = w - m, mid = w / 2;
    final hull = Path()
      ..moveTo(w * 0.35, top)
      ..lineTo(l - w * 0.6, top)
      ..cubicTo(l - w * 0.15, top, l - w * 0.1, bottom, l - w * 0.6, bottom)
      ..lineTo(w * 0.35, bottom)
      ..quadraticBezierTo(w * 0.12, mid, w * 0.35, top)
      ..close();

    // Lemes na popa.
    final fins = Path()
      ..moveTo(w * 0.32, mid)
      ..lineTo(w * 0.12, top - w * 0.08)
      ..lineTo(w * 0.2, mid)
      ..lineTo(w * 0.12, bottom + w * 0.08)
      ..close();
    final dark = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: sunk
            ? [_hullLight, _hull, _hullDark]
            : const [Color(0xFF5B6E79), Color(0xFF34444F), Color(0xFF1C2A33)],
      ).createShader(Rect.fromLTRB(0, top, 1, bottom));

    _shadow(canvas, hull);
    canvas.drawPath(fins, Paint()..color = _hullDark);
    canvas.drawPath(hull, dark);
    canvas.drawPath(hull, _outline);

    // Torre (vela) e periscópio.
    final sail = RRect.fromLTRBR(
      l * 0.5,
      mid - w * 0.12,
      l * 0.5 + w * 0.55,
      mid + w * 0.12,
      Radius.circular(w * 0.12),
    );
    canvas.drawRRect(sail, Paint()..color = sunk ? _hullLight : Sea.hull);
    canvas.drawRRect(sail, _outline);
    canvas.drawCircle(
      Offset(l * 0.5 + w * 0.4, mid),
      w * 0.04,
      Paint()..color = _detail,
    );

    // Escotilhas.
    final hatch = Paint()..color = _detail.withValues(alpha: 0.35);
    for (final x in [l * 0.28, l * 0.36, l * 0.8]) {
      canvas.drawCircle(Offset(x, mid), w * 0.035, hatch);
    }
  }

  void _boat(Canvas canvas, double l, double w) {
    final m = w * 0.22;
    final hull = _hullPath(l, w, m, bow: 0.65);
    _shadow(canvas, hull);
    canvas.drawPath(
      hull,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sunk
              ? [_hullLight, _hull, _hullDark]
              : const [Color(0xFFF0F4F6), Color(0xFFC9D6DD), Color(0xFF8FA6B5)],
        ).createShader(Rect.fromLTRB(0, m, 1, w - m)),
    );
    canvas.drawPath(hull, _outline);

    // Faixa colorida no casco.
    final stripe = Paint()
      ..color = sunk ? _hullDark : Sea.buoy
      ..strokeWidth = max(1.5, w * 0.05);
    canvas.drawLine(
      Offset(w * 0.25, w - m - w * 0.07),
      Offset(l - w * 0.6, w - m - w * 0.07),
      stripe,
    );

    // Cabine com para-brisa.
    final cabin = RRect.fromLTRBR(
      l * 0.3,
      w * 0.36,
      l * 0.58,
      w * 0.64,
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(cabin, Paint()..color = _hull);
    canvas.drawRRect(cabin, _outline);
    canvas.drawRRect(
      RRect.fromLTRBR(
        l * 0.53,
        w * 0.39,
        l * 0.58,
        w * 0.61,
        Radius.circular(w * 0.03),
      ),
      Paint()..color = sunk ? _detail : const Color(0xFF6FC3E8),
    );
    // Motor de popa.
    canvas.drawRect(
      Rect.fromLTWH(w * 0.04, w * 0.44, w * 0.14, w * 0.12),
      Paint()..color = _hullDark,
    );
  }

  /// Rachaduras e manchas de óleo no navio afundado.
  void _cracks(Canvas canvas, double l, double w) {
    final crack = Paint()
      ..color = const Color(0xCC1A0806)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1, w * 0.035)
      ..strokeJoin = StrokeJoin.round;
    for (var i = 0; i < size; i++) {
      final x = w * (i + 0.5);
      final path = Path()
        ..moveTo(x - w * 0.15, w * 0.3)
        ..lineTo(x, w * 0.45)
        ..lineTo(x - w * 0.06, w * 0.55)
        ..lineTo(x + w * 0.12, w * 0.7);
      canvas.drawPath(path, crack);
    }
  }

  @override
  bool shouldRepaint(ShipPainter old) =>
      old.type != type ||
      old.size != size ||
      old.horizontal != horizontal ||
      old.sunk != sunk;
}

/// Respingo de tiro na água: anéis concêntricos.
class SplashPainter extends CustomPainter {
  const SplashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..color = Sea.foam.withValues(alpha: 0.35)
      ..strokeWidth = max(1, r * 0.1);
    canvas.drawCircle(c, r * 0.85, ring);
    canvas.drawCircle(
      c,
      r * 0.55,
      ring..color = Sea.foam.withValues(alpha: 0.6),
    );
    canvas.drawCircle(c, r * 0.22, Paint()..color = Sea.foam);
  }

  @override
  bool shouldRepaint(SplashPainter old) => false;
}
