/// Hiệu ứng mùa lễ: tuyết rơi nhẹ phía sau nội dung (chỉ thấy ở các khoảng
/// trống giữa các thẻ) và pháo giấy khi hoàn thành thử thách.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../app/seasonal.dart';
import '../app/theme.dart';

/// Lớp tuyết rơi. Không nhận chạm. Tắt khi máy bật "Giảm chuyển động" hoặc
/// khi không phải mùa Noel.
class SnowLayer extends StatefulWidget {
  const SnowLayer({super.key, this.flakes = 38});

  final int flakes;

  @override
  State<SnowLayer> createState() => _SnowLayerState();
}

class _Flake {
  _Flake(Random r)
      : x = r.nextDouble(),
        y = r.nextDouble(),
        radius = 1.4 + r.nextDouble() * 2.6,
        speed = 0.018 + r.nextDouble() * 0.03,
        sway = r.nextDouble() * pi * 2,
        swaySpeed = 0.6 + r.nextDouble() * 0.9;

  double x;
  double y;
  final double radius;
  final double speed; // Phần chiều cao màn hình mỗi giây.
  final double sway;
  final double swaySpeed;
}

class _SnowLayerState extends State<SnowLayer>
    with SingleTickerProviderStateMixin {
  late final List<_Flake> _flakes;
  Ticker? _ticker;
  Duration _last = Duration.zero;
  double _time = 0;

  @override
  void initState() {
    super.initState();
    final random = Random(12);
    _flakes = [for (var i = 0; i < widget.flakes; i++) _Flake(random)];
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    _time += dt;
    for (final flake in _flakes) {
      flake.y += flake.speed * dt;
      if (flake.y > 1.05) {
        flake.y = -0.05;
      }
    }
    setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate =
        Seasonal.decorations && !MediaQuery.disableAnimationsOf(context);
    if (animate && _ticker == null) {
      _ticker = createTicker(_tick)..start();
    } else if (!animate && _ticker != null) {
      _ticker!.dispose();
      _ticker = null;
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Seasonal.decorations) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _SnowPainter(_flakes, _time, TichiColors.dark),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.flakes, this.time, this.dark);

  final List<_Flake> flakes;
  final double time;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    // Nền sáng màu kem: tuyết xanh xám nhạt mới nhìn thấy; nền tối: trắng.
    final paint = Paint()
      ..color = dark
          ? Colors.white.withValues(alpha: 0.55)
          : const Color(0xFF9DB8AE).withValues(alpha: 0.55);
    for (final f in flakes) {
      final dx = sin(time * f.swaySpeed + f.sway) * 10;
      canvas.drawCircle(
          Offset(f.x * size.width + dx, f.y * size.height), f.radius, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) => true;
}

/// Pháo giấy bung một lần (khoảng 1,8 giây) rồi tự tắt.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..forward();
  final _pieces = List.generate(60, (i) => i);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _ConfettiPainter(_controller.value, _pieces.length),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.count);

  final double t;
  final int count;

  static const _colors = [
    Color(0xFFD7263D),
    Color(0xFFD6A84F),
    Color(0xFF0B4F3F),
    Color(0xFF5CC79E),
    Color(0xFFFFFFFF),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1) return;
    final random = Random(3);
    final origin = Offset(size.width / 2, size.height * 0.35);
    for (var i = 0; i < count; i++) {
      final angle = random.nextDouble() * pi * 2;
      final speed = 220 + random.nextDouble() * 320;
      final spin = random.nextDouble() * 8;
      final dx = cos(angle) * speed * t;
      final dy = sin(angle) * speed * t + 520 * t * t; // rơi xuống theo trọng lực
      final paint = Paint()
        ..color = _colors[i % _colors.length].withValues(alpha: 1 - t);
      canvas.save();
      canvas.translate(origin.dx + dx, origin.dy + dy);
      canvas.rotate(spin * t * pi);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              const Rect.fromLTWH(-4, -2.5, 8, 5), const Radius.circular(1.5)),
          paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
