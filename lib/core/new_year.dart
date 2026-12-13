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
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 34,
            child: AgGarland(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 38, 18, 20),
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
          left: -size * 0.08,
          top: -size * 0.62,
          child: Transform.rotate(
            angle: -0.08,
            child: SvgPicture.asset('assets/icons/newyear/santa_hat.svg',
                width: size * 1.35),
          ),
        ),
      ]),
    );
  }
}


/// Гирлянда: провод провисает дугами, лампочки мигают по очереди.
class AgGarland extends StatefulWidget {
  const AgGarland({super.key, this.sags = 5});

  final int sags;

  @override
  State<AgGarland> createState() => _AgGarlandState();
}

class _AgGarlandState extends State<AgGarland>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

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
          builder: (_, __) => CustomPaint(
            size: Size.infinite,
            painter: _GarlandPainter(widget.sags, _c.value),
          ),
        ),
      ),
    );
  }
}

class _GarlandPainter extends CustomPainter {
  _GarlandPainter(this.sags, this.t);

  final int sags;
  final double t; // 0..1

  static const _colors = [
    Color(0xFFFF3B30),
    Color(0xFFFFD60A),
    Color(0xFF34C759),
    Color(0xFF0A84FF),
    Color(0xFFFF9F0A),
  ];

  Offset _q(Offset a, Offset c, Offset b, double u) => Offset(
        (1 - u) * (1 - u) * a.dx + 2 * (1 - u) * u * c.dx + u * u * b.dx,
        (1 - u) * (1 - u) * a.dy + 2 * (1 - u) * u * c.dy + u * u * b.dy,
      );

  @override
  void paint(Canvas canvas, Size size) {
    final wire = Paint()
      ..color = const Color(0xFF3E5C3A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    final step = size.width / sags;
    const top = 2.0;
    final sag = size.height * 0.55;
    final path = Path()..moveTo(0, top);
    final bulbs = <Offset>[];
    for (var i = 0; i < sags; i++) {
      final a = Offset(i * step, top);
      final b = Offset((i + 1) * step, top);
      final c = Offset(a.dx + step / 2, top + sag * 2);
      path.quadraticBezierTo(c.dx, c.dy, b.dx, b.dy);
      for (final u in const [0.2, 0.5, 0.8]) {
        bulbs.add(_q(a, c, b, u));
      }
    }
    canvas.drawPath(path, wire);

    final glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final cap = Paint()..color = const Color(0xFF2B3A2A);
    final bulb = Paint();
    for (var i = 0; i < bulbs.length; i++) {
      final p = bulbs[i];
      final color = _colors[i % _colors.length];
      // мигают волной: у каждой лампочки своя фаза
      final phase = (t * 2 * math.pi) + i * 0.9;
      final on = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(phase));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: p + const Offset(0, 2), width: 4, height: 4),
          const Radius.circular(1),
        ),
        cap,
      );
      final center = p + const Offset(0, 8);
      glow.color = color.withValues(alpha: 0.55 * on);
      canvas.drawCircle(center, 7, glow);
      bulb.color = color.withValues(alpha: on);
      canvas.drawOval(
        Rect.fromCenter(center: center, width: 7, height: 10),
        bulb,
      );
    }
  }

  @override
  bool shouldRepaint(_GarlandPainter old) => old.t != t;
}
