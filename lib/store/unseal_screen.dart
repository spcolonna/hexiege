import 'dart:math';

import 'package:flutter/material.dart';

import '../i18n/i18n.dart';
import '../ui/fx/sfx.dart';
import '../ui/theme/hex_theme.dart';
import '../ui/theme/ui_style.dart';
import '../ui/widgets/skin_kit.dart';

/// Festejo de la compra de la historia: el sello de papel (封印) que tapaba los
/// Actos tiembla, un tajo de tinta lo parte en dos, se quema en brasas y deja
/// ver a Ren y Aya frente al Oni; cierra con el hanko 解 estampado.
Future<void> showStoryUnsealed(BuildContext context) => Navigator.of(context, rootNavigator: true).push(
  PageRouteBuilder<void>(
    opaque: false,
    barrierDismissible: false,
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (_, _, _) => const UnsealScreen(),
    transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
  ),
);

const _paper = Color(0xFFF1E6CC);
const _vermilion = Color(0xFFB3261E);
const _ink = Color(0xFF0B0809);
const _seconds = 4.2; // largo de la secuencia (4200 ms)

/// Momentos de la secuencia, en segundos.
const _land = 0.35, _slashAt = 1.45, _splitAt = 1.7, _revealAt = 1.9, _stampAt = 2.95, _textAt = 3.15;

class UnsealScreen extends StatefulWidget {
  const UnsealScreen({super.key});

  @override
  State<UnsealScreen> createState() => _UnsealScreenState();
}

class _UnsealScreenState extends State<UnsealScreen> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 4200));
  final _embers = _Ember.burst(Random(7));
  final _fired = <double>{};
  bool _skipped = false;

  /// Golpes de sonido y vibración atados a la línea de tiempo.
  late final _cues = <double, VoidCallback>{
    _land: () {
      SoundBoard.instance.play(Sfx.stamp, volume: 0.7);
      Haptics.medium();
    },
    0.5: () => SoundBoard.instance.play(Sfx.heartbeat),
    _splitAt: () {
      SoundBoard.instance.play(Sfx.ability);
      Haptics.double();
    },
    _stampAt: () {
      SoundBoard.instance.play(Sfx.stamp);
      Haptics.heavy();
    },
    _textAt: () => SoundBoard.instance.play(Sfx.victory),
  };

  @override
  void initState() {
    super.initState();
    _c.addListener(_cue);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status != AnimationStatus.dismissed) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _skip();
    } else {
      _c.forward();
    }
  }

  void _cue() {
    if (_skipped) return;
    final s = _c.value * _seconds;
    for (final e in _cues.entries) {
      if (s >= e.key && _fired.add(e.key)) e.value();
    }
  }

  /// Un toque salta al final; solo suena el cierre.
  void _skip() {
    if (_c.isCompleted) return;
    _skipped = true;
    _c.value = 1;
    if (!_fired.contains(_textAt)) SoundBoard.instance.play(Sfx.victory);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = HexTheme.of(context);
    final skin = Skin.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final s = _c.value * _seconds;
            double phase(double from, double length) => ((s - from) / length).clamp(0.0, 1.0);
            final textIn = phase(_textAt, 0.7);
            return Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -0.3),
                      radius: 1.1,
                      colors: [
                        Color.lerp(_ink, t.danger, 0.22 * phase(0.2, 1.3) * (1 - 0.5 * phase(_splitAt, 1)))!,
                        _ink,
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final w = min(c.maxWidth, 440.0);
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _Stage(width: w, s: s, embers: _embers),
                              const SizedBox(height: 26),
                              _Rise(
                                v: textIn,
                                child: Text(
                                  tr('store.unsealed'),
                                  textAlign: TextAlign.center,
                                  style: skin.display(30, color: t.gold),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _Rise(
                                v: phase(_textAt + 0.12, 0.7),
                                child: Text(
                                  tr('store.thanks'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 16, height: 1.35, color: _paper),
                                ),
                              ),
                              const SizedBox(height: 18),
                              for (final (i, (glyph, key)) in [('戦', 'store.item1'), ('鬼', 'store.item2'), ('巻', 'store.item3')].indexed)
                                _Rise(
                                  v: phase(_textAt + 0.25 + 0.12 * i, 0.6),
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Row(
                                      children: [
                                        KanjiBadge(glyph, size: 30, color: t.gold),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            tr(key),
                                            style: TextStyle(fontSize: 14, height: 1.3, color: _paper.withValues(alpha: 0.92)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              _Rise(
                                v: phase(_textAt + 0.65, 0.6),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 4, bottom: 18),
                                  child: Text(
                                    tr('store.unsealedHint'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 13, height: 1.35, color: _paper.withValues(alpha: 0.65)),
                                  ),
                                ),
                              ),
                              IgnorePointer(
                                ignoring: !_c.isCompleted,
                                child: Opacity(
                                  opacity: phase(_textAt + 0.75, 0.3),
                                  child: SkinPrimaryButton(
                                    label: tr('store.unsealedGo'),
                                    glyph: '道',
                                    color: t.gold,
                                    onPressed: () => Navigator.of(context).pop(),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Entra subiendo y apareciendo.
class _Rise extends StatelessWidget {
  final double v;
  final Widget child;
  const _Rise({required this.v, required this.child});

  @override
  Widget build(BuildContext context) {
    final e = Curves.easeOutCubic.transform(v);
    return Opacity(
      opacity: e,
      child: Transform.translate(offset: Offset(0, 14 * (1 - e)), child: child),
    );
  }
}

/// El cuadro central: la ilustración que se revela con tinta, el sello encima
/// (con el tajo, las brasas y la onda hexagonal) y el hanko final.
class _Stage extends StatelessWidget {
  final double width;
  final double s;
  final List<_Ember> embers;
  const _Stage({required this.width, required this.s, required this.embers});

  @override
  Widget build(BuildContext context) {
    final h = width * 2 / 3;
    final reveal = Curves.easeOutQuart.transform(((s - _revealAt) / 1.0).clamp(0.0, 1.0));
    final stamp = ((s - _stampAt) / 0.2).clamp(0.0, 1.0);
    final hanko = width * 0.2;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (reveal > 0)
            Positioned.fill(
              child: ClipPath(
                clipper: _InkBlot(reveal),
                child: Transform.scale(
                  scale: 1.1 - 0.1 * reveal,
                  child: Image.asset('assets/story/art_seal.webp', fit: BoxFit.cover),
                ),
              ),
            ),
          Positioned.fill(
            child: CustomPaint(painter: _SealPainter(s: s, embers: embers)),
          ),
          if (stamp > 0)
            Positioned(
              right: width * 0.04,
              bottom: h * 0.05,
              child: Opacity(
                opacity: min(1, stamp * 3),
                child: Transform.rotate(
                  angle: -0.14,
                  child: Transform.scale(
                    scale: 1 + 1.4 * pow(1 - stamp, 2),
                    child: _Hanko(size: hanko),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Sello rojo de hanko con 解 (abrir, desatar).
class _Hanko extends StatelessWidget {
  final double size;
  const _Hanko({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _vermilion.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(size * 0.14),
        border: Border.all(color: _paper.withValues(alpha: 0.9), width: size * 0.045),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Text(
        '解',
        style: TextStyle(fontFamily: 'YujiSyuku', fontSize: size * 0.66, height: 1, color: _paper),
      ),
    );
  }
}

/// Mancha de tinta que crece con borde irregular.
class _InkBlot extends CustomClipper<Path> {
  final double v;
  _InkBlot(this.v);

  @override
  Path getClip(Size size) {
    final c = size.center(Offset.zero);
    final r = v * size.longestSide * 0.62;
    final p = Path();
    const n = 96;
    for (var i = 0; i <= n; i++) {
      final a = i / n * 2 * pi;
      final wobble = 1 + (1 - v) * (0.12 * sin(7 * a + 1.3) + 0.07 * sin(13 * a + 0.4) + 0.04 * sin(23 * a + 2.1));
      final pt = c + Offset(cos(a), sin(a)) * r * wobble;
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  @override
  bool shouldReclip(_InkBlot old) => old.v != v;
}

/// Brasa o trozo de papel que sale del sello al romperse.
class _Ember {
  final Offset dir;
  final double speed, size, spin, delay;
  final int kind; // 0 brasa dorada, 1 brasa roja, 2 papel
  const _Ember(this.dir, this.speed, this.size, this.spin, this.delay, this.kind);

  static List<_Ember> burst(Random r) => [
    for (var i = 0; i < 64; i++)
      _Ember(
        Offset.fromDirection(r.nextDouble() * 2 * pi),
        0.25 + r.nextDouble() * 0.55,
        1.2 + r.nextDouble() * 2.6,
        (r.nextDouble() - 0.5) * 14,
        r.nextDouble() * 0.25,
        i % 5 == 0 ? 2 : (i.isEven ? 0 : 1),
      ),
  ];
}

class _SealPainter extends CustomPainter {
  final double s;
  final List<_Ember> embers;
  _SealPainter({required this.s, required this.embers});

  double _phase(double from, double length) => ((s - from) / length).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final oh = size.height * 0.92;
    final ow = oh * 0.36;

    // Brasa que late detrás del sello mientras resiste.
    final strain = _phase(_land, _splitAt - _land);
    final glowA = s < _splitAt ? 0.15 + 0.55 * strain : 0.7 * (1 - _phase(_splitAt, 0.6));
    if (glowA > 0) {
      canvas.drawCircle(
        c,
        ow * (1.3 + 0.5 * strain + 0.08 * sin(s * 14)),
        Paint()
          ..color = _vermilion.withValues(alpha: glowA)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, ow * 0.6),
      );
    }

    // Onda hexagonal (el tablero) al romperse: dorada y luego roja.
    for (final (delay, color) in [(0.0, const Color(0xFFE8C26A)), (0.12, _vermilion)]) {
      final e = Curves.easeOutCubic.transform(_phase(_splitAt + delay, 0.85));
      if (e <= 0 || e >= 1) continue;
      final r = ow * 0.6 + size.width * 0.75 * e;
      final hex = Path();
      for (var i = 0; i < 6; i++) {
        final pt = c + Offset.fromDirection(pi / 6 + i * pi / 3, r);
        i == 0 ? hex.moveTo(pt.dx, pt.dy) : hex.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(
        hex..close(),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7 * (1 - e) + 1
          ..color = color.withValues(alpha: 0.9 * (1 - e)),
      );
    }

    // El sello: entero hasta el tajo, después dos mitades que se separan.
    final drop = Curves.easeInCubic.transform(_phase(0, _land));
    if (drop > 0) {
      final slashDir = Offset.fromDirection(0.95); // de arriba-izquierda a abajo-derecha
      final normal = Offset(-slashDir.dy, slashDir.dx);
      final apart = Curves.easeOutCubic.transform(_phase(_splitAt, 0.9));
      final fade = 1 - _phase(_splitAt + 0.35, 0.6);
      final shake = s < _splitAt && s > _land ? strain * strain * ow * 0.05 : 0.0;
      final jitter = Offset(sin(s * 61) * shake, cos(s * 47) * shake * 0.6);
      final y0 = -(1 - drop) * size.height * 0.5;
      final scale = 1.15 - 0.15 * drop;
      if (fade > 0) {
        for (final side in [-1.0, 1.0]) {
          canvas.save();
          canvas.translate(c.dx + jitter.dx, c.dy + y0 + jitter.dy);
          if (apart > 0) {
            canvas.translate(normal.dx * side * ow * 0.9 * apart, normal.dy * side * ow * 0.9 * apart + oh * 0.25 * apart * apart);
            canvas.rotate(side * 0.35 * apart);
          }
          canvas.scale(scale);
          if (s >= _splitAt) {
            // Mitad del papel de cada lado de la línea del tajo.
            final far = oh * 2;
            canvas.clipPath(
              Path()
                ..moveTo(-slashDir.dx * far, -slashDir.dy * far)
                ..lineTo(slashDir.dx * far, slashDir.dy * far)
                ..lineTo(slashDir.dx * far + normal.dx * side * far, slashDir.dy * far + normal.dy * side * far)
                ..lineTo(-slashDir.dx * far + normal.dx * side * far, -slashDir.dy * far + normal.dy * side * far)
                ..close(),
            );
          }
          _ofuda(canvas, ow, oh, fade, strain);
          canvas.restore();
          if (s < _splitAt) break; // entero: se dibuja una vez
        }
      }

      // Tajo de tinta bermellón.
      final draw = _phase(_slashAt, _splitAt - _slashAt);
      final gone = _phase(_splitAt + 0.1, 0.5);
      if (draw > 0 && gone < 1) {
        final len = oh * 0.85;
        final a = c - slashDir * len;
        final path = Path();
        const n = 28;
        final left = <Offset>[], right = <Offset>[];
        for (var i = 0; i <= n; i++) {
          final u = i / n * draw;
          final pt = a + slashDir * (2 * len * u);
          final w = ow * 0.11 * pow(sin(pi * (i / n)), 0.7) * (1 - gone);
          left.add(pt + normal * w);
          right.add(pt - normal * w);
        }
        path.addPolygon([...left, ...right.reversed], true);
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFFE8C26A).withValues(alpha: 0.8 * (1 - gone))
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, ow * 0.08),
        );
        canvas.drawPath(path, Paint()..color = _vermilion.withValues(alpha: 1 - gone));
      }
    }

    // Brasas que suben y papel quemado que cae.
    for (final e in embers) {
      final age = _phase(_splitAt + e.delay, 1.9);
      if (age <= 0 || age >= 1) continue;
      final out = Curves.easeOutCubic.transform(age) * size.width * e.speed;
      final drift = e.kind == 2 ? Offset(0, size.height * 0.5 * age * age) : Offset(0, -size.height * 0.35 * age * age);
      final pt = c + e.dir * out + drift;
      final a = (1 - age) * (e.kind == 2 ? 0.9 : 1);
      if (e.kind == 2) {
        canvas.save();
        canvas.translate(pt.dx, pt.dy);
        canvas.rotate(e.spin * age);
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: e.size * 3.2, height: e.size * 2.2),
          Paint()..color = Color.lerp(_paper, const Color(0xFF3A2A20), age)!.withValues(alpha: a),
        );
        canvas.restore();
      } else {
        final col = e.kind == 0 ? const Color(0xFFF2CF7A) : const Color(0xFFE0452F);
        canvas.drawCircle(
          pt,
          e.size * 2.2,
          Paint()
            ..color = col.withValues(alpha: a * 0.35)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, e.size * 1.5),
        );
        canvas.drawCircle(pt, e.size * (1 - 0.5 * age), Paint()..color = col.withValues(alpha: a));
      }
    }
  }

  /// Talismán de papel con 封印 en bermellón y grietas de luz que crecen.
  void _ofuda(Canvas canvas, double w, double h, double alpha, double strain) {
    final rect = Rect.fromCenter(center: Offset.zero, width: w, height: h);
    canvas.drawRect(
      rect.shift(Offset(0, h * 0.02)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5 * alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.08),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_paper, const Color(0xFFE3D3AE)],
        ).createShader(rect)
        ..color = Colors.white.withValues(alpha: alpha),
    );
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..color = _vermilion.withValues(alpha: alpha);
    canvas.drawRect(rect.deflate(w * 0.07), border..strokeWidth = w * 0.035);
    canvas.drawRect(rect.deflate(w * 0.14), border..strokeWidth = w * 0.012);
    for (final (i, ch) in ['封', '印'].indexed) {
      final tp = TextPainter(
        text: TextSpan(
          text: ch,
          style: TextStyle(fontFamily: 'YujiSyuku', fontSize: w * 0.62, height: 1, color: _vermilion.withValues(alpha: alpha)),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -h * 0.34 + i * h * 0.36));
    }
    // Grietas doradas: líneas quebradas que salen del centro.
    if (strain > 0.15) {
      final grow = (strain - 0.15) / 0.85;
      final crack = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFF6D98A).withValues(alpha: alpha);
      final r = Random(3);
      for (var k = 0; k < 6; k++) {
        var p = Offset(0, h * 0.02);
        var a = k / 6 * 2 * pi + r.nextDouble() * 0.5;
        final path = Path()..moveTo(p.dx, p.dy);
        for (var j = 0; j < 5; j++) {
          a += (r.nextDouble() - 0.5) * 1.1;
          p += Offset.fromDirection(a, h * 0.09 * grow);
          path.lineTo(p.dx.clamp(-w / 2, w / 2), p.dy.clamp(-h / 2, h / 2));
        }
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.06
            ..color = const Color(0xFFF2B84A).withValues(alpha: 0.45 * alpha)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.04),
        );
        canvas.drawPath(path, crack..strokeWidth = w * 0.018);
      }
    }
  }

  @override
  bool shouldRepaint(_SealPainter old) => old.s != s;
}
