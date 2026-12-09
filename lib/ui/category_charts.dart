/// Hai biểu đồ tròn trong tab Giao dịch: tỷ lệ chi và tỷ lệ thu theo danh
/// mục của tháng đang xem. Chạm vào một biểu đồ để xem đủ mọi danh mục.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/store.dart';
import '../app/theme.dart';
import '../core/finance/money.dart';
import '../core/l10n.dart';
import 'icons.dart';

/// Màu dự phòng khi hai danh mục trùng màu.
const List<String> _spareColors = [
  'orange', 'blue', 'purple', 'pink', 'teal', 'gold', 'green', 'red',
  'emerald', 'stone',
];

/// Gán màu cho từng phần: màu của danh mục, trùng thì lấy màu dự phòng.
List<Color> _sliceColors(List<CategorySlice> slices) {
  final used = <String>{};
  final colors = <Color>[];
  for (final slice in slices) {
    var key = slice.color ?? 'stone';
    if (used.contains(key)) {
      key = _spareColors.firstWhere((c) => !used.contains(c),
          orElse: () => 'stone');
    }
    used.add(key);
    colors.add(tintFor(key).foreground);
  }
  return colors;
}

/// Phần trăm làm tròn, các phần nhỏ hơn 1% hiện "<1%".
String _percent(int part, int total) {
  if (total <= 0) return '0%';
  final value = part * 100 / total;
  if (value > 0 && value < 1) return '<1%';
  return '${value.round()}%';
}

class CategoryCharts extends StatelessWidget {
  const CategoryCharts({super.key, required this.year, required this.month});

  final int year;
  final int month;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final currency = store.baseCurrency;
    final expense = store.categoryBreakdown(year, month, 'EXPENSE');
    final income = store.categoryBreakdown(year, month, 'INCOME');
    return Card(
      key: const Key('category-charts'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('Tỷ lệ theo danh mục', 'By category'),
                style: TichiText.section),
            const SizedBox(height: 14),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _DonutColumn(
                      key: const Key('chart-EXPENSE'),
                      title: tr('Chi', 'Spent'),
                      emptyText: tr('Chưa có khoản chi', 'No spending yet'),
                      slices: expense,
                      currency: currency,
                      animationKey: 'E$year-$month',
                    ),
                  ),
                  VerticalDivider(
                      width: 24, thickness: 1, color: TichiColors.line),
                  Expanded(
                    child: _DonutColumn(
                      key: const Key('chart-INCOME'),
                      title: tr('Thu', 'Income'),
                      emptyText: tr('Chưa có khoản thu', 'No income yet'),
                      slices: income,
                      currency: currency,
                      animationKey: 'I$year-$month',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              tr('Chạm vào biểu đồ để xem đủ các danh mục',
                  'Tap a chart to see every category'),
              style: TichiText.label,
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutColumn extends StatelessWidget {
  const _DonutColumn({
    super.key,
    required this.title,
    required this.emptyText,
    required this.slices,
    required this.currency,
    required this.animationKey,
  });

  final String title;
  final String emptyText;
  final List<CategorySlice> slices;
  final String currency;
  final String animationKey;

  @override
  Widget build(BuildContext context) {
    final total = slices.fold<int>(0, (sum, s) => sum + s.amountMinor);
    final colors = _sliceColors(slices);
    final shown = slices.length > 4 ? 3 : slices.length;
    final restAmount = slices.skip(shown).fold<int>(0, (s, e) => s + e.amountMinor);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: slices.isEmpty
          ? null
          : () => _showDetail(context, total, colors),
      child: Column(children: [
        SizedBox(
          width: 128,
          height: 128,
          child: TweenAnimationBuilder<double>(
            key: ValueKey('$animationKey-$total'),
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 750),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => CustomPaint(
              painter: _DonutPainter(
                values: [for (final s in slices) s.amountMinor],
                colors: colors,
                progress: t,
                track: TichiColors.track,
              ),
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(title, style: TichiText.label),
                  const SizedBox(height: 2),
                  Text(
                    total == 0 ? '0' : compactAmount(total, currency)
                        .replaceFirst('+', ''),
                    style: TextStyle(
                      fontFamily: 'InterDisplay',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: TichiColors.ink,
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (slices.isEmpty)
          Text(emptyText,
              textAlign: TextAlign.center, style: TichiText.caption)
        else ...[
          for (var i = 0; i < shown; i++)
            _LegendRow(
              color: colors[i],
              name: slices[i].name,
              percent: _percent(slices[i].amountMinor, total),
            ),
          if (restAmount > 0)
            _LegendRow(
              color: TichiColors.muted,
              name: tr('Còn lại', 'Others'),
              percent: _percent(restAmount, total),
            ),
        ],
      ]),
    );
  }

  void _showDetail(BuildContext context, int total, List<Color> colors) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.75),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              Row(children: [
                Expanded(child: Text(title, style: TichiText.section)),
                Text(formatMinor(total, currency),
                    style: TichiText.amount),
              ]),
              const SizedBox(height: 14),
              for (var i = 0; i < slices.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        IconAvatar(
                            icon: slices[i].icon,
                            color: slices[i].color,
                            size: 32),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(slices[i].name,
                              style: TextStyle(
                                  fontSize: 15, color: TichiColors.ink)),
                        ),
                        Text(_percent(slices[i].amountMinor, total),
                            style: TichiText.label),
                        const SizedBox(width: 10),
                        Text(formatMinor(slices[i].amountMinor, currency),
                            style: TichiText.amount),
                      ]),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: total == 0
                              ? 0
                              : slices[i].amountMinor / total,
                          minHeight: 6,
                          backgroundColor: TichiColors.track,
                          color: colors[i],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow(
      {required this.color, required this.name, required this.percent});

  final Color color;
  final String name;
  final String percent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: TichiColors.ink)),
        ),
        const SizedBox(width: 4),
        Text(percent,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: TichiColors.muted,
                fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
  }
}

/// Vòng tròn rỗng giữa, mỗi phần một màu, có khe hở nhỏ giữa các phần.
/// [progress] từ 0 tới 1 để vẽ dần khi mở.
class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.colors,
    required this.progress,
    required this.track,
  });

  final List<int> values;
  final List<Color> colors;
  final double progress;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: size.shortestSide / 2 - stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, pi * 2, false, base);
    final total = values.fold<int>(0, (a, b) => a + b);
    if (total <= 0) return;
    final gap = values.length > 1 ? 0.035 : 0.0;
    var start = -pi / 2;
    final sweepAll = pi * 2 * progress;
    for (var i = 0; i < values.length; i++) {
      final sweep = sweepAll * values[i] / total;
      final drawn = sweep - gap;
      if (drawn > 0) {
        canvas.drawArc(
            rect,
            start + gap / 2,
            drawn,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = stroke
              ..strokeCap = StrokeCap.butt
              ..color = colors[i]);
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      old.progress != progress ||
      old.values != values ||
      old.colors != colors ||
      old.track != track;
}
