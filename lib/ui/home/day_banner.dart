import 'dart:math' as math;

import 'package:diary/app/i18n.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DayBanner extends StatelessWidget {
  const DayBanner({super.key, required this.quote});
  final String quote;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final now = DateTime.now();
    final zh = isZh(context);
    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 560;
        final inset = compact ? 20.0 : 32.0;
        return Card(
          elevation: 0,
          child: CustomPaint(
            painter: _Lake(t.colorScheme),
            child: Container(
              constraints: BoxConstraints(minHeight: compact ? 156 : 184),
              padding: EdgeInsets.fromLTRB(
                inset,
                22,
                box.maxWidth * (compact ? .39 : .5),
                24,
              ),
              alignment: Alignment.centerLeft,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat(
                      zh ? 'yyyy年  ·  EEEE' : 'EEEE  ·  yyyy',
                      zh ? 'zh_CN' : 'en_US',
                    ).format(now),
                    style: t.textTheme.labelLarge!.copyWith(
                      color: t.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      DateFormat(
                        zh ? 'M月d日' : 'MMMM d',
                        zh ? 'zh_CN' : 'en_US',
                      ).format(now),
                      style: t.textTheme.headlineLarge!.copyWith(
                        fontSize: compact ? 32 : 40,
                      ),
                    ),
                  ),
                  if (quote.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      quote,
                      maxLines: compact ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.textTheme.bodyMedium!.copyWith(
                        color: t.colorScheme.onSurfaceVariant,
                        fontSize: compact ? 13 : 15,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A fixed seed keeps the ridges and reflections still during theme changes.
class _Lake extends CustomPainter {
  const _Lake(this.colors);
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(83);
    final w = size.width, h = size.height;
    final dark = colors.brightness == Brightness.dark;
    final paper = colors.surfaceContainerLowest;
    final ink = dark
        ? Color.lerp(colors.primary, Colors.black, .83)!
        : Color.lerp(colors.primary, Colors.black, .26)!;
    Color tint(double amount) => Color.lerp(paper, colors.primary, amount)!;
    final sky = tint(dark ? .12 : .13);
    final light = dark ? const Color(0xFFFFEBC1) : const Color(0xFFFFC77B);
    final rect = Offset.zero & size;
    final brush = Paint();
    canvas.drawRect(
      rect,
      brush
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            tint(dark ? .28 : .35),
            Color.lerp(sky, light, dark ? .04 : .26)!,
            tint(.36),
          ],
          stops: const [0, .59, 1],
        ).createShader(rect),
    );
    final sun = Offset(w * .764, h * .327);
    final radius = math.min(w * .067, h * .159);
    canvas.drawCircle(
      sun,
      radius * 2.3,
      brush
        ..shader = RadialGradient(
          colors: [light.withValues(alpha: .58), light.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: sun, radius: radius * 2.3)),
    );
    brush.shader = null;
    canvas.drawCircle(sun, radius, brush..color = light);
    if (dark) {
      for (var i = 0; i < 40; i++) {
        canvas.drawCircle(
          Offset(w * random.nextDouble(), h * .44 * random.nextDouble()),
          random.nextDouble() + .2,
          brush..color = Colors.white54,
        );
      }
    }
    for (var i = 0; i < 22; i++) {
      final p = Offset(
        w * random.nextDouble(),
        h * (.21 + random.nextDouble() * .35),
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: p,
          width: random.nextDouble() * w * .15,
          height: random.nextDouble() * 3,
        ),
        brush..color = Colors.white.withValues(alpha: dark ? .07 : .27),
      );
    }
    void ridge(
      List<double> heights,
      Color color,
      double base, {
      bool pines = false,
    }) {
      final start = pines ? w * .80 : 0.0;
      final path = Path()..moveTo(start, h * base);
      for (double x = start; x < w + 1; x += 1) {
        final f = (x / w).clamp(0, .99999) * (heights.length - 1);
        final j = f.floor();
        final y =
            h * (heights[j] + (heights[j + 1] - heights[j]) * (f - j)) +
            math.sin(x / 14) * 2 +
            math.sin(x / 6) +
            random.nextDouble() * 1.6;
        path.lineTo(x, math.min(y, h * base));
        if (pines && x > w * .87 && random.nextDouble() < .38) {
          final length =
              (.02 + random.nextDouble() * .18) * h * (x / w - .87) / .13;
          canvas.drawPath(
            Path()
              ..moveTo(x - length * .17, y + 3)
              ..lineTo(x, y - length)
              ..lineTo(x + length * .17, y + 3)
              ..close(),
            brush..color = color,
          );
        }
      }
      canvas.drawPath(
        path
          ..lineTo(w, h * base)
          ..close(),
        brush..color = color,
      );
    }

    ridge(
      [.6, .43, .49, .38, .52, .46, .31, .44, .56, .42, .28, .4, .33],
      tint(dark ? .35 : .36),
      .71,
    );
    ridge(
      [.55, .5, .43, .54, .46, .36, .49, .61, .53, .43, .38],
      tint(dark ? .24 : .52),
      .71,
    );
    ridge(
      [.44, .35, .51, .48, .55, .49, .58, .66, .62, .52, .5],
      tint(dark ? .13 : .68),
      .71,
    );
    final water = Rect.fromLTRB(0, h * .7, w, h);
    canvas.drawRect(
      water,
      brush
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tint(dark ? .35 : .21), tint(dark ? .1 : .54)],
        ).createShader(water),
    );
    brush.shader = null;
    for (var i = 0; i < 135; i++) {
      final y = random.nextDouble();
      final x = i < 30
          ? (.764 + (random.nextDouble() - .5) * .09)
          : random.nextDouble();
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * x, h * (.70 + y * .30)),
          width: random.nextDouble() * w * .045,
          height: .55 + random.nextDouble(),
        ),
        brush
          ..color = (i < 30 ? light : Colors.white).withValues(
            alpha: i < 30 ? .66 : .29,
          ),
      );
    }
    ridge(
      [.65, .61, .54, .62, .7, .76, .79, .80, .81, .73, .53],
      ink,
      .8,
      pines: true,
    );
    final scale = math.min(w / 470, h / 175);
    canvas.save();
    canvas.translate(.683 * w, .827 * h);
    canvas.scale(scale);
    canvas.drawPath(
      Path()
        ..moveTo(-12, 0)
        ..lineTo(13, 0)
        ..lineTo(8, 4)
        ..lineTo(-7, 4)
        ..close(),
      brush..color = ink,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-1, -28)
        ..lineTo(-1, -2)
        ..lineTo(-11, -2)
        ..close()
        ..moveTo(1, -23)
        ..lineTo(10, -3)
        ..lineTo(1, -3)
        ..close(),
      brush..color = const Color(0xFFFFF9EB),
    );
    canvas.restore();
    brush
      ..color = dark ? Colors.white70 : ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (final (x, y, r) in [
      (.605, .21, 6.0),
      (.638, .154, 4.0),
      (.664, .235, 4.5),
    ]) {
      final a = x * w, b = y * h, d = r * scale;
      canvas.drawPath(
        Path()
          ..moveTo(a - d, b)
          ..quadraticBezierTo(a - d * .3, b, a, b + d * .6)
          ..quadraticBezierTo(a + d * .2, b, a + d, b - d * .2),
        brush,
      );
    }
    // Keep the text edge quiet, including on narrow screens.
    canvas.drawRect(
      rect,
      brush
        ..style = PaintingStyle.fill
        ..color = Colors.white
        ..shader = LinearGradient(
          colors: [sky, sky.withValues(alpha: .96), sky.withValues(alpha: 0)],
          stops: [0, w < 560 ? .51 : .37, w < 560 ? .72 : .66],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Lake oldDelegate) => oldDelegate.colors != colors;
}
