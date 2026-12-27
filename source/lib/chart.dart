import 'package:flutter/material.dart';

import 'dart:math';

import 'stats.dart';

const bg = Color(0xff070e1d),
    panel = Color(0xff111a29),
    line = Color(0xff263951),
    muted = Color(0xff9cacc3),
    ink = Color(0xfff1f5fe),
    mint = Color(0xff54e4bc),
    rose = Color(0xffff8398),
    gold = Color(0xffffc568),
    blue = Color(0xff89acff);

class PricePlot extends CustomPainter {
  final List bars;
  final bool candles, mini;
  final double reveal;
  final int? cursor;
  PricePlot(
    this.bars, {
    this.candles = false,
    this.mini = false,
    this.reveal = 1,
    this.cursor,
  });
  @override
  void paint(Canvas c, Size s) {
    if (bars.isEmpty || s.width < 15) return;
    final wide = s.width > 450;
    final w =
            s.width -
            (mini
                ? 0
                : wide
                ? 90
                : 70),
        h = s.height - (mini ? 0 : 32);
    final n = bars.length;
    double hi = bars
        .map<double>((b) => b[candles ? 2 : 4].toDouble())
        .reduce(max);
    double lo = bars
        .map<double>((b) => b[candles ? 3 : 4].toDouble())
        .reduce(min);
    final pad = max((hi - lo) * .1, hi.abs() * .0001);
    hi += pad;
    lo -= pad;
    double x(int i) => w * (i + .5) / n;
    double y(num val) => h * (hi - val) / (hi - lo);
    void label(String t, double dx, double dy, [Color col = muted]) {
      final p = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            fontSize: wide ? 11 : 10,
            color: col,
            fontFamily: 'DM Sans',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(
        c,
        Offset(
          dx.clamp(0, max(0.0, s.width - p.width)).toDouble(),
          dy - p.height / 2,
        ),
      );
    }

    final pen = Paint()
      ..strokeWidth = 1
      ..isAntiAlias = true;
    if (!mini) {
      for (int i = 0; i <= 5; i++) {
        final v = h * i / 5;
        c.drawLine(Offset(0, v), Offset(w, v), pen..color = line);
        label(numText(hi - (hi - lo) * i / 5), w + 9, v);
      }
      final m = min(wide ? 6 : 4, n);
      for (int i = 0; i < m; i++) {
        final k = (i * (n - 1) / max(1, m - 1)).round();
        c.drawLine(
          Offset(x(k), 0),
          Offset(x(k), h),
          pen..color = line.withValues(alpha: .45),
        );
        label(bars[k][0].substring(5), min(x(k) - 14, w - 27), h + 20);
      }
    }
    final end = bars.last[4];
    final color = end >= bars.first[4] ? mint : rose;
    c.save();
    c.clipRect(Rect.fromLTRB(-1, -3, w * reveal + 1, h + 3));
    if (candles) {
      for (int i = 0; i < n; i++) {
        final b = bars[i];
        final p = Paint()..color = b[4] >= b[1] ? mint : rose;
        c.drawLine(
          Offset(x(i), y(b[2])),
          Offset(x(i), y(b[3])),
          p..strokeWidth = 1.2,
        );
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(x(i), (y(b[1]) + y(b[4])) / 2),
              width: max(1, w / n * .64),
              height: max(1.4, (y(b[1]) - y(b[4])).abs()),
            ),
            const Radius.circular(1),
          ),
          p,
        );
      }
    } else {
      final path = Path()..moveTo(0, y(bars[0][4]));
      for (int i = 0; i < n; i++) path.lineTo(x(i), y(bars[i][4]));
      final fill = Path.from(path)
        ..lineTo(x(n - 1), h)
        ..lineTo(0, h)
        ..close();
      c.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withValues(alpha: .24),
              color.withValues(alpha: .005),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
      c.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = mini ? 1.5 : 2.3
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );
      if (!mini)
        c.drawCircle(Offset(x(n - 1), y(end)), 4, Paint()..color = color);
    }
    if (!mini && n > 9) {
      final avg = Path();
      for (int i = 9; i < n; i++) {
        var avgY = y(
          bars.sublist(i - 9, i + 1).fold<double>(0, (a, b) => a + b[4]) / 10,
        );
        if (i == 9) {
          avg.moveTo(x(i), avgY);
        } else {
          avg.lineTo(x(i), avgY);
        }
      }
      c.drawPath(
        avg,
        Paint()
          ..color = gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    c.restore();
    if (cursor != null && cursor! < n) {
      final k = cursor!, a = x(k), b = y(bars[k][4]);
      final cross = Paint()..color = muted;
      c.drawLine(Offset(a, 0), Offset(a, h), cross);
      c.drawLine(Offset(0, b), Offset(w, b), cross);
      c.drawCircle(Offset(a, b), 5, Paint()..color = ink);
    }
  }

  @override
  bool shouldRepaint(PricePlot old) => true;
}

class ChartView extends StatefulWidget {
  final List bars;
  final bool candles;
  const ChartView(this.bars, this.candles, {super.key});
  @override
  State<ChartView> createState() => _ChartState();
}

class _ChartState extends State<ChartView> {
  int? at;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final bars = widget.bars;
      final b = bars[at ?? bars.length - 1];
      void move(Offset p) {
        setState(
          () => at =
              (p.dx *
                      bars.length /
                      (size.maxWidth - (size.maxWidth > 450 ? 90 : 70)))
                  .floor()
                  .clamp(0, bars.length - 1),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 3,
            children: [
              Text(b[0]),
              for (int j = 1; j <= 4; j++)
                Text('${' OHLC'[j]}  ${numText(b[j])}'),
              if (bars.length >= 10)
                const Text('━  SMA 10', style: TextStyle(color: gold)),
            ],
          ),
          const SizedBox(height: 18),
          MouseRegion(
            onHover: (e) => move(e.localPosition),
            onExit: (_) => setState(() => at = null),
            child: GestureDetector(
              onTapDown: (d) => move(d.localPosition),
              onHorizontalDragUpdate: (d) => move(d.localPosition),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds:MediaQuery.disableAnimationsOf(context)?0:650),
                curve: Curves.easeOutCubic,
                builder: (context, t, child) => CustomPaint(
                  size: Size(size.maxWidth, size.maxWidth > 520 ? 298 : 228),
                  painter: PricePlot(
                    bars,
                    candles: widget.candles,
                    cursor: at,
                    reveal: t,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
