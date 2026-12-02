/// Logo Tichi vẽ bằng code (chữ t ghép từ đồng xu), nét sắc ở mọi cỡ.
library;

import 'package:flutter/material.dart';

import '../app/seasonal.dart';
import '../app/theme.dart';

const Color tichiCream = Color(0xFFF6F4EF);
const Color tichiGold = Color(0xFFD6A84F);

/// Chỉ phần hình chữ t, không có nền. [size] là cạnh của khung vuông.
class TichiLogoMark extends StatelessWidget {
  const TichiLogoMark({
    super.key,
    this.size = 96,
    this.coinColor = tichiCream,
    this.barColor = tichiGold,
    this.hat,
  });

  final double size;
  final Color coinColor;
  final Color barColor;

  /// Đội mũ Noel. Để trống thì tự đội trong mùa Noel.
  final bool? hat;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Logo Tichi',
      image: true,
      child: CustomPaint(
        size: Size.square(size),
        painter:
            _MarkPainter(coinColor, barColor, hat ?? Seasonal.decorations),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.coin, this.bar, this.hat);

  final Color coin;
  final Color bar;
  final bool hat;

  @override
  void paint(Canvas canvas, Size size) {
    // Toạ độ theo khung 100 × 100, giống file logo SVG.
    final s = size.width / 100;
    void pill(double x, double y, double w, double h, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x * s, y * s, w * s, h * s), Radius.circular(h * s / 2)),
        Paint()..color = color,
      );
    }

    pill(41, 14, 18, 11, coin);
    pill(24, 30, 52, 12, bar);
    pill(41, 47, 18, 11, coin);
    pill(41, 63, 18, 11, coin);
    pill(41, 79, 31, 11, coin);
    if (hat) _paintHat(canvas, s);
  }

  /// Mũ ông già Noel đội lên đồng xu trên cùng, cùng toạ độ khung 100 × 100.
  void _paintHat(Canvas canvas, double s) {
    Path shape(List<List<double>> points) {
      final path = Path()..moveTo(points.first[0] * s, points.first[1] * s);
      for (final p in points.skip(1)) {
        path.lineTo(p[0] * s, p[1] * s);
      }
      return path..close();
    }

    canvas.drawPath(
        shape(const [
          [37, 17], [40, 10], [45, 5], [52, 2.5], [59, 3.5], [65, 6.5],
          [70, 10.5], [73.5, 14], [70, 15.5], [65, 12], [60, 10.5], [63, 17],
        ]),
        Paint()..color = const Color(0xFFD7263D));
    canvas.drawPath(
        shape(const [
          [52, 2.5], [59, 3.5], [65, 6.5], [60, 10.5], [55, 9],
        ]),
        Paint()..color = const Color(0xFFB0182C));
    final fur = Paint()..color = Colors.white;
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(34 * s, 14 * s, 66 * s, 21.5 * s),
            Radius.circular(3.75 * s)),
        fur);
    canvas.drawCircle(Offset(74 * s, 15 * s), 4.6 * s, fur);
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.coin != coin || old.bar != bar || old.hat != hat;
}

/// Biểu tượng app đầy đủ: nền xanh bo góc và chữ t.
class TichiAppIcon extends StatelessWidget {
  const TichiAppIcon({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: TichiColors.brand,
        borderRadius: BorderRadius.circular(size * 0.23),
      ),
      child: TichiLogoMark(size: size),
    );
  }
}
