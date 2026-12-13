// AG_NY1 — новогоднее оформление: снег и поздравление на главном экране.
// Включается само с 10 декабря по 14 января, без обновления приложения.
// Для проверки в веб-версии: ?ny=1 — включить, ?ny=0 — выключить.
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'i18n.dart';

bool agNewYearSeason([DateTime? now]) {
  if (kIsWeb) {
    final flag = Uri.base.queryParameters['ny'];
    if (flag == '1') return true;
    if (flag == '0') return false;
  }
  final d = now ?? DateTime.now();
  return (d.month == 12 && d.day >= 10) || (d.month == 1 && d.day <= 14);
}

/// Поздравление для главного экрана.
class AgNewYearGreeting extends StatelessWidget {
  const AgNewYearGreeting({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final year = now.month == 12 ? now.year + 1 : now.year;
    final title = now.month == 12
        ? tr('С наступающим Новым годом!')
        : tr('С Новым годом!');

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF0E2A47),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -16,
            top: -16,
            child: Opacity(
              opacity: 0.16,
              child: SvgPicture.asset('assets/icons/newyear/snowflake.svg',
                  width: 120, height: 120),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SvgPicture.asset('assets/icons/newyear/tree.svg',
                        width: 26, height: 30),
                    const SizedBox(width: 8),
                    Text(
                      '$year',
                      style: const TextStyle(
                        color: Color(0xFFFFD60A),
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('Команда AG Service желает вам ровных дорог, тёплого гаража и надёжного автомобиля. Спасибо, что вы с нами!'),
                  style: const TextStyle(
                    color: Color(0xFFD5E2F0),
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Падающий снег поверх экрана. Не мешает нажатиям.
class AgSnow extends StatefulWidget {
  const AgSnow({super.key, this.count = 40});

  final int count;

  @override
  State<AgSnow> createState() => _AgSnowState();
}

class _Flake {
  _Flake(math.Random r)
      : x = r.nextDouble(),
        y = r.nextDouble(),
        size = 1.5 + r.nextDouble() * 3,
        speed = 0.03 + r.nextDouble() * 0.05,
        drift = r.nextDouble() * math.pi * 2,
        opacity = 0.45 + r.nextDouble() * 0.5;

  final double x, y, size, speed, drift, opacity;
}

class _AgSnowState extends State<AgSnow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  )..repeat();
  late final List<_Flake> _flakes = List.generate(
    widget.count,
    (_) => _Flake(_rnd),
  );
  static final _rnd = math.Random(7);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, __) => CustomPaint(
            size: Size.infinite,
            painter: _SnowPainter(
              _flakes,
              _c.value * 60,
              Theme.of(context).brightness == Brightness.dark
                  ? Colors.white
                  : const Color(0xFF8DB8E2),
            ),
          ),
        ),
      ),
    );
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.flakes, this.t, this.color);

  final List<_Flake> flakes;
  final double t; // секунды
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final f in flakes) {
      final y = ((f.y + f.speed * t) % 1.0) * (size.height + 20) - 10;
      final x = f.x * size.width + math.sin(t * 0.8 + f.drift) * 12;
      paint.color = color.withValues(alpha: f.opacity);
      canvas.drawCircle(Offset(x, y), f.size, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) => old.t != t;
}


/// Логотип с шапкой Деда Мороза (в новогодний сезон).
class AgNewYearLogo extends StatelessWidget {
  const AgNewYearLogo({super.key, required this.child, this.size = 44});

  final Widget child;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (!agNewYearSeason()) return child;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(clipBehavior: Clip.none, children: [
        child,
        Positioned(
          left: -size * 0.16,
          top: -size * 0.42,
          child: Transform.rotate(
            angle: -0.28,
            child: SvgPicture.asset('assets/icons/newyear/santa_hat.svg',
                width: size * 0.78),
          ),
        ),
      ]),
    );
  }
}
