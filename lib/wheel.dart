import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'palette.dart';

/// 후보 n개를 판에 몇 칸으로 놓는지. 2→8칸, 3→6칸, 4→8칸, 5~12→n칸(A,B,A,B… 반복).
int slotCount(int n) => switch (n) { 2 => 8, 3 => 6, 4 => 8, _ => n };

/// 칸마다 꽂는 핀 수. 8칸까지는 판 전체 핀이 14~18개, 9칸부터는 칸마다 2개.
/// 칸 안쪽에 핀이 하나는 있어야 「핀에 걸려 섬」을 만들 수 있어 2개 아래로 내려가지 않는다.
int pinsPerSlot(int slots) => max(2, (16 / slots).round());

/// 후보 n개(2개 이상)일 때 판 전체 핀 수와 이웃한 핀 사이 각도(°).
int pinCount(int n) => slotCount(n) * pinsPerSlot(slotCount(n));
double pinGap(int n) => 360 / pinCount(n);

/// 판이 [angle]°(위쪽 0°, 시계 방향 +) 돌았을 때 맨 위 딸깍판 아래에 있는 칸.
int slotAt(double angle, int slots) => ((-angle) % 360 / (360 / slots)).floor() % slots;

/// 한 번 돌리기의 계획. 돌기 전에 당첨 후보를 같은 확률로 정하고, 판이 그 칸에 서도록 움직임을 정한다.
/// 판의 움직임은 결과를 바꾸지 않는다. 손 방향·빠르기는 도는 모습에만 쓴다.
class SpinPlan {
  SpinPlan._(this.winner, this.slot, this.dir, this.from, this.peak, this.rest, this.v0, this.vp, this.dur);

  static const _tau = 0.18; // 처음 가속하는 시간(초)
  static const bounce = 0.24; // 핀에 걸려 되밀리는 시간(초)
  static const _back = Cubic(0.22, 0.61, 0.36, 1);

  final int winner, slot, dir; // 뽑힌 후보, 판의 칸, 1=시계 방향 -1=반대
  final double from, peak, rest; // 시작·가장 멀리 간·멈춘 각도(°)
  final double v0, vp, dur; // 시작·최고 빠르기(°/s), 되밀림 전까지 걸리는 시간(초)

  /// [speed]는 손으로 튕긴 빠르기(°/s). 버튼은 0이고 중간 길이(4.9초)로 돈다.
  factory SpinPlan.make(Random rng, int n, double from, {int dir = 1, double speed = 0}) {
    final slots = slotCount(n), m = pinsPerSlot(slots);
    final w = 360 / slots, q = w / m;
    final winner = rng.nextInt(n); // 모든 후보가 정확히 1/n
    final slot = winner + n * rng.nextInt(slots ~/ n); // 같은 후보가 여러 칸이면 그중 하나
    final inner = slot * w + (1 + rng.nextInt(m - 1)) * q; // 칸 경계가 아닌 안쪽 핀
    final kind = rng.nextDouble();
    final double stop; // 딸깍판이 가리킬 판 위 각도
    var back = 0.0;
    if (kind < 0.5) {
      stop = slot * w + (rng.nextInt(m) + 0.4 + 0.2 * rng.nextDouble()) * q; // 핀 사이에 섬
    } else if (kind < 0.75) {
      stop = inner - dir * (1.5 + 1.5 * rng.nextDouble()); // 핀을 겨우 넘고 섬
    } else {
      stop = inner + dir * 0.8; // 핀에 걸렸다가
      back = 1 + rng.nextDouble(); // 1~2° 되밀림
    }
    final travel = (4 + rng.nextInt(2)) * 360 + (dir * (-stop - from)) % 360;
    final peak = from + dir * travel;
    final v0 = min(speed, 1200.0);
    final dur = speed == 0 ? 4.9 : 5.2 - 0.6 * ((speed - 200) / 1000).clamp(0.0, 1.0);
    final vp = (travel - v0 * _tau / 2) / (_tau / 2 + (dur - _tau) / 3);
    return SpinPlan._(winner, slot, dir, from, peak, peak - dir * back, v0, vp, dur);
  }

  /// 되밀림까지 끝나는 시각(초).
  double get end => rest == peak ? dur : dur + bounce;

  /// t초에 판 각도. 처음 0.18초 가속, 그 뒤 빠르기가 (1-u)²로 줄어 정확히 [peak]에 선다.
  double angleAt(double t) {
    if (t <= 0) return from;
    if (t < dur) return from + dir * _travel(t);
    if (rest == peak) return peak;
    return peak + (rest - peak) * _back.transform(((t - dur) / bounce).clamp(0.0, 1.0));
  }

  double _travel(double t) {
    if (t < _tau) {
      final x = t / _tau;
      return v0 * t + (vp - v0) * _tau * (x * x * x - x * x * x * x / 2);
    }
    final a = 1 - (t - _tau) / (dur - _tau);
    return _tau * (v0 + vp) / 2 + vp * (dur - _tau) * (1 - a * a * a) / 3;
  }

  /// t초에 판이 도는 빠르기(°/s).
  double speedAt(double t) {
    if (t < _tau) {
      final x = (t / _tau).clamp(0.0, 1.0);
      return v0 + (vp - v0) * x * x * (3 - 2 * x);
    }
    if (t >= dur) return 0;
    final a = 1 - (t - _tau) / (dur - _tau);
    return vp * a * a;
  }
}

/// 판 그림의 기준 크기. 지름 336인 판 위로 딸깍판이 23 나온다. 화면에서는 FittedBox로 맞춘다.
const wheelBox = Size(336, 359);

/// [wheelBox] 안에서 판의 가운데.
const wheelCenter = Offset(168, 191);

const _c = Offset(168, 168); // 판(336×336) 안쪽 좌표의 가운데
const _face = 154.0; // 색 칸 반지름 (테두리 14)
const _square = Size.square(336);

/// 한국어 낱말 가운데서 줄이 바뀌지 않게 글자 사이를 붙인다(CSS keep-all 흉내).
String keepAll(String s) => s.split(' ').map((w) => w.characters.join('⁠')).join(' ');

/// 폴더 화면의 핀 돌림판. 각도·딸깍판·글자 흐림은 바깥에서 바뀌고, 바뀐 층만 다시 그린다.
class PinWheel extends StatelessWidget {
  const PinWheel({
    super.key,
    required this.names,
    required this.angle,
    required this.flap,
    required this.textFade,
    this.win = -1,
    this.lit = false,
  });

  final List<String> names;
  final ValueListenable<double> angle, flap, textFade;

  /// 뽑힌 칸. [lit]일 때 나머지 칸을 어둡게 하고 이 칸에 테두리를 두른다.
  final int win;
  final bool lit;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final n = names.length;
    Widget layer(CustomPainter painter) => RepaintBoundary(child: CustomPaint(size: _square, painter: painter));
    return SizedBox.fromSize(
      size: wheelBox,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned(top: 23, child: layer(_RimPainter(p))),
        Positioned(
          top: 23,
          child: ValueListenableBuilder<double>(
            valueListenable: angle,
            builder: (_, a, child) => Transform.rotate(angle: a * pi / 180, child: child),
            child: RepaintBoundary(
              child: Stack(children: [
                CustomPaint(size: _square, painter: _FacePainter(p, n)),
                ValueListenableBuilder<double>(
                  valueListenable: textFade,
                  builder: (_, v, child) => Opacity(opacity: v, child: child),
                  child: layer(_LabelPainter(p, names)),
                ),
                AnimatedOpacity(
                  opacity: lit ? 1 : 0,
                  duration: Duration(milliseconds: lit ? 220 : 140),
                  curve: Curves.easeOutCubic,
                  child: CustomPaint(size: _square, painter: _DimPainter(win, n < 2 ? 0 : slotCount(n))),
                ),
                CustomPaint(size: _square, painter: _HubPainter(p)),
              ]),
            ),
          ),
        ),
        Positioned(top: 23, child: layer(_LightPainter())),
        if (n >= 2)
          Positioned(
            top: 23,
            child: RepaintBoundary(
              child: CustomPaint(size: _square, painter: _PinsPainter(p, pinCount(n), angle)),
            ),
          ),
        Positioned(
          left: 153,
          top: 0,
          child: ValueListenableBuilder<double>(
            valueListenable: flap,
            // 축은 30×54 그림의 (15, 11). 가운데(15, 27)에서 위로 16.
            builder: (_, f, child) => Transform.rotate(angle: f * pi / 180, origin: const Offset(0, -16), child: child),
            child: RepaintBoundary(child: CustomPaint(size: const Size(30, 54), painter: _FlapPainter(p))),
          ),
        ),
      ]),
    );
  }
}

/// 홈 폴더 줄의 작은 판. 실제 후보 색으로 칸을 나누고, 이름·핀은 그리지 않는다.
class MiniWheel extends StatelessWidget {
  const MiniWheel({super.key, required this.count, required this.size, this.flapper = false});
  final int count;
  final double size;
  final bool flapper;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _MiniPainter(Palette.of(context), count, flapper));
}

Offset _on(Offset c, double deg, double r) => c + Offset(sin(deg * pi / 180), -cos(deg * pi / 180)) * r;

/// 155° 방향으로 밝은 금색에서 어두운 금색으로 가는 테두리 칠.
Paint _rimPaint(Palette p, Offset c, double r) {
  const a = 155 * pi / 180;
  final d = Offset(sin(a), -cos(a)) * (r * (sin(a).abs() + cos(a).abs()));
  return Paint()..shader = ui.Gradient.linear(c - d, c + d, [p.rimHi, p.rimMid, p.rimLo], [0, 0.52, 1]);
}

void _wedges(Canvas canvas, Palette p, Offset c, double r, int n, double sepWidth) {
  final s = slotCount(n), w = 360 / s;
  final rect = Rect.fromCircle(center: c, radius: r);
  for (var j = 0; j < s; j++) {
    canvas.drawArc(rect, (j * w - 90) * pi / 180, w * pi / 180, true, Paint()..color = p.slots[j % n]);
  }
  final sep = Paint()
    ..color = p.sep
    ..strokeWidth = sepWidth;
  for (var j = 0; j < s; j++) {
    canvas.drawLine(c, _on(c, j * w, r), sep);
  }
}

void _wood(Canvas canvas, Palette p, Offset c, double r, double ringGap) {
  canvas.drawCircle(c, r, Paint()..shader = ui.Gradient.radial(c, r, [p.wood, p.woodLo]));
  final ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1
    ..color = const Color(0x0D000000);
  for (var rr = ringGap; rr < r; rr += ringGap) {
    canvas.drawCircle(c, rr, ring);
  }
}

/// 맨 위 가죽 딸깍판(30×54 좌표). 축은 (15, 11).
void paintFlapper(Canvas canvas, Palette p, {double line = 1.5, bool detail = true}) {
  final body = Path()
    ..moveTo(15, 3)
    ..cubicTo(23, 3, 27, 9, 27, 16)
    ..cubicTo(27, 28, 20, 41, 15, 51)
    ..cubicTo(10, 41, 3, 28, 3, 16)
    ..cubicTo(3, 9, 7, 3, 15, 3)
    ..close();
  canvas.drawPath(
      body.shift(const Offset(0, 2)),
      Paint()
        ..color = const Color(0x59000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1));
  canvas.drawPath(body, Paint()..color = p.flap);
  canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = line
        ..color = p.flapLine);
  final pivot = Paint()..color = p.rimMid;
  if (detail) {
    final stitch = Path()
      ..moveTo(15, 7.5)
      ..cubicTo(20.5, 7.5, 23, 11.5, 23, 16)
      ..cubicTo(23, 26, 18.5, 36.5, 15, 44)
      ..cubicTo(11.5, 36.5, 7, 26, 7, 16)
      ..cubicTo(7, 11.5, 9.5, 7.5, 15, 7.5)
      ..close();
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = p.flapLine.withValues(alpha: 0.45);
    for (final m in stitch.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 4.2) {
        canvas.drawPath(m.extractPath(d, d + 2), dash);
      }
    }
  }
  canvas.drawCircle(const Offset(15, 11), 5.5, pivot);
  canvas.drawCircle(
      const Offset(15, 11),
      5.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = p.rimLo);
  if (detail) {
    canvas.drawCircle(const Offset(13.6, 9.6), 2, Paint()..color = p.rimHi);
    canvas.drawLine(
        const Offset(11.6, 11),
        const Offset(18.4, 11),
        Paint()
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..color = p.rimLo);
  }
}

class _RimPainter extends CustomPainter {
  _RimPainter(this.p);
  final Palette p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
        _c + const Offset(0, 10),
        168,
        Paint()
          ..color = const Color(0x3D000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13));
    canvas.drawCircle(_c, 168, _rimPaint(p, _c, 168));
    canvas.drawArc(
        Rect.fromCircle(center: _c, radius: 167.5),
        -pi * 0.9,
        pi * 0.8,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x59FFFFFF));
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.p != p;
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.p, this.n);
  final Palette p;
  final int n;

  @override
  void paint(Canvas canvas, Size size) {
    if (n >= 2) {
      _wedges(canvas, p, _c, _face, n, 1.6);
    } else if (n == 1) {
      canvas.drawCircle(_c, _face, Paint()..color = p.slots[0]);
    } else {
      _wood(canvas, p, _c, _face, 6);
    }
  }

  @override
  bool shouldRepaint(_FacePainter old) => old.p != p || old.n != n;
}

class _LabelPainter extends CustomPainter {
  // 폴더의 후보 목록은 제자리에서 바뀌므로 그릴 때의 이름을 따로 떠 둔다.
  _LabelPainter(this.p, List<String> names) : names = List.of(names);
  final Palette p;
  final List<String> names;

  @override
  void paint(Canvas canvas, Size size) {
    final n = names.length;
    if (n == 0) return;
    final s = n == 1 ? 1 : slotCount(n);
    if (s >= 9) return _paintRadial(canvas, s);
    final w = 360 / s;
    final fs = s <= 6 ? 22.0 : 18.0;
    final h = 2 * fs * 1.12 + 2;
    // 칸 안에 들어가는 글자 상자 폭. 후보 1개면 판 전체를 쓰니 넓게, 가운데 쪽에 둔다.
    final bw = s == 1 ? 180.0 : min(130.0, 2 * (118 - h / 2) * tan(w / 2 * pi / 180) * 0.97);
    final radius = s == 1 ? 84.0 : 118.0;
    TextStyle style(double size, Color color) =>
        TextStyle(fontFamily: font, fontSize: size, fontWeight: FontWeight.w700, height: 1.12, color: color);
    // 띄어쓰기 없는 낱말이 칸보다 넓으면 낱말 중간이 끊기지 않게 글자를 13까지 줄인다.
    double fit(String name) {
      var size = fs;
      for (final word in name.split(' ')) {
        while (size > 13) {
          final tp = TextPainter(text: TextSpan(text: word, style: style(size, p.ink)), textDirection: TextDirection.ltr)
            ..layout();
          final fits = tp.width <= bw;
          tp.dispose();
          if (fits) break;
          size -= 1;
        }
      }
      return size;
    }

    final sizes = [for (final name in names) fit(name)];
    for (var j = 0; j < s; j++) {
      final i = j % n;
      final tp = TextPainter(
        text: TextSpan(text: keepAll(names[i]), style: style(sizes[i], p.slotInk[i])),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        maxLines: 2,
        ellipsis: '…',
      )..layout(minWidth: bw, maxWidth: bw);
      canvas
        ..save()
        ..translate(_c.dx, _c.dy)
        ..rotate(s == 1 ? 0 : (j + 0.5) * w * pi / 180)
        ..translate(0, -radius);
      tp.paint(canvas, Offset(-bw / 2, -tp.height / 2));
      canvas.restore();
      tp.dispose();
    }
  }

  /// 9칸부터는 칸이 좁아 가로로는 네 글자도 안 들어간다. 이름을 가운데에서 바깥으로 한 줄로 쓴다.
  void _paintRadial(Canvas canvas, int s) {
    const outer = 146.0, inner = 44.0, length = outer - inner; // 축(반지름 32) 바깥부터 테두리 안쪽까지
    final w = 360 / s;
    TextStyle style(double size, Color color) =>
        TextStyle(fontFamily: font, fontSize: size, fontWeight: FontWeight.w700, height: 1.1, color: color);
    for (var j = 0; j < s; j++) {
      var size = 17.0;
      TextPainter make() => TextPainter(
            text: TextSpan(text: names[j], style: style(size, p.slotInk[j])),
            textAlign: TextAlign.right,
            textDirection: TextDirection.ltr,
            maxLines: 1,
            ellipsis: '…',
          )..layout(minWidth: length, maxWidth: length);
      var tp = make();
      // 길면 12까지 줄이고, 그래도 넘치면 말줄임표.
      while (tp.didExceedMaxLines && size > 12) {
        tp.dispose();
        size -= 1;
        tp = make();
      }
      canvas
        ..save()
        ..translate(_c.dx, _c.dy)
        ..rotate(((j + 0.5) * w - 90) * pi / 180);
      tp.paint(canvas, Offset(inner, -tp.height / 2));
      canvas.restore();
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_LabelPainter old) => old.p != p || !listEquals(old.names, names);
}

class _DimPainter extends CustomPainter {
  _DimPainter(this.win, this.slots);
  final int win, slots;

  @override
  void paint(Canvas canvas, Size size) {
    if (slots < 2 || win < 0 || win >= slots) return;
    final w = 360 / slots, a0 = win * w, a1 = a0 + w;
    canvas.drawArc(Rect.fromCircle(center: _c, radius: _face), (a1 - 90) * pi / 180, (360 - w) * pi / 180, true,
        Paint()..color = const Color(0x73000000));
    final start = _on(_c, a0, 36), outer = _on(_c, a0, 151), inner = _on(_c, a1, 36);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(outer.dx, outer.dy)
      ..arcTo(Rect.fromCircle(center: _c, radius: 151), (a0 - 90) * pi / 180, w * pi / 180, false)
      ..lineTo(inner.dx, inner.dy)
      ..arcTo(Rect.fromCircle(center: _c, radius: 36), (a1 - 90) * pi / 180, -w * pi / 180, false)
      ..close();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
        path,
        line
          ..color = const Color(0xFF2A1D14)
          ..strokeWidth = 5);
    canvas.drawPath(
        path,
        line
          ..color = const Color(0xFFFFF8EA)
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(_DimPainter old) => old.win != win || old.slots != slots;
}

class _HubPainter extends CustomPainter {
  _HubPainter(this.p);
  final Palette p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
        _c,
        32,
        Paint()
          ..color = const Color(0x61000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5));
    canvas.drawCircle(_c, 32, Paint()..shader = ui.Gradient.radial(_c, 32, [p.hubHi, p.hub, p.hubLo], [0, 0.62, 1]));
    canvas.drawCircle(
        _c,
        30.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = p.rimMid);
    canvas.drawCircle(_c, 9, Paint()..shader = ui.Gradient.radial(_c, 9, [p.rimHi, p.rimMid, p.rimLo], [0, 0.7, 1]));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: _c, width: 12, height: 2), const Radius.circular(1)),
        Paint()..color = p.hubLo);
  }

  @override
  bool shouldRepaint(_HubPainter old) => old.p != p;
}

/// 판 위에 고정된 빛과 그림자. 판이 돌아도 움직이지 않는다.
class _LightPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: _c, radius: _face)));
    canvas.drawCircle(
        _c,
        _face,
        Paint()
          ..shader = ui.Gradient.radial(const Offset(168, 155.7), 226.6,
              const [Color(0x12FFFFFF), Color(0x00FFFFFF), Color(0x1A000000)], const [0, 0.48, 1]));
    canvas.drawCircle(
        _c + const Offset(0, 3),
        _face + 10,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 20
          ..color = const Color(0x33000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5));
    canvas.restore();
    canvas.drawCircle(
        _c,
        _face - 0.75,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x7328190A));
  }

  @override
  bool shouldRepaint(_LightPainter old) => false;
}

/// 테두리에 꽂힌 핀. 위치만 판과 함께 돌고, 반짝임·그림자 방향은 화면에 고정된다.
class _PinsPainter extends CustomPainter {
  _PinsPainter(this.p, this.count, this.angle) : super(repaint: angle);
  final Palette p;
  final int count;
  final ValueListenable<double> angle;

  static final _shadow = Paint()
    ..color = const Color(0x73000000)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.75);
  static final _edge = Paint()..color = const Color(0xFF8F8B80);
  static final _shine = Paint()..color = const Color(0xFFFFFFFF);
  late final _body = Paint()..color = p.pin;

  @override
  void paint(Canvas canvas, Size size) {
    for (var j = 0; j < count; j++) {
      final o = _on(_c, j * 360 / count + angle.value, 161);
      canvas.drawCircle(o + const Offset(0, 1.5), 4, _shadow);
      canvas.drawCircle(o, 4, _edge);
      canvas.drawCircle(o + const Offset(-0.35, -0.45), 3.2, _body);
      canvas.drawCircle(o + const Offset(-0.9, -1.3), 1.3, _shine);
    }
  }

  @override
  bool shouldRepaint(_PinsPainter old) => old.p != p || old.count != count || old.angle != angle;
}

class _FlapPainter extends CustomPainter {
  _FlapPainter(this.p);
  final Palette p;

  @override
  void paint(Canvas canvas, Size size) => paintFlapper(canvas, p);

  @override
  bool shouldRepaint(_FlapPainter old) => old.p != p;
}

class _MiniPainter extends CustomPainter {
  _MiniPainter(this.p, this.n, this.flapper);
  final Palette p;
  final int n;
  final bool flapper;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width, r = s / 2, c = Offset(r, r);
    final big = s > 100;
    canvas.drawCircle(
        c + Offset(0, big ? 6 : 2),
        r,
        Paint()
          ..color = const Color(0x38000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, big ? 8 : 2.5));
    canvas.drawCircle(c, r, _rimPaint(p, c, r));
    final fr = r - s / 20; // 테두리 60→3, 132→6.6
    if (n >= 2) {
      _wedges(canvas, p, c, fr, n, 1.2);
    } else {
      _wood(canvas, p, c, fr, big ? 6 : 4);
    }
    canvas.drawCircle(
        c,
        fr,
        Paint()
          ..shader = ui.Gradient.radial(c - Offset(0, fr * 0.08), fr * 1.47,
              const [Color(0x14FFFFFF), Color(0x00FFFFFF), Color(0x1F000000)], const [0, 0.5, 1]));
    canvas.drawCircle(
        c,
        fr - 0.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x6628190A));
    final hr = s * 0.1, hb = big ? 2.0 : 1.5; // 가운데 축 60→지름 12, 132→26
    if (big) {
      canvas.drawCircle(
          c,
          hr,
          Paint()
            ..color = const Color(0x59000000)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    }
    canvas.drawCircle(c, hr, Paint()..color = p.hub);
    canvas.drawCircle(
        c,
        hr - hb / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = hb
          ..color = p.rimMid);
    if (flapper) {
      canvas
        ..save()
        ..translate(r - 9, -8)
        ..scale(0.6);
      paintFlapper(canvas, p, line: 2, detail: false);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_MiniPainter old) => old.p != p || old.n != n || old.flapper != flapper;
}
