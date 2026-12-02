/// Thanh tab nổi dạng kính. Tab đang chọn là một viên nền nhạt (không viền)
/// nở rộng ra và chữ chú thích trượt ra cạnh biểu tượng; các tab khác chỉ
/// còn biểu tượng. Mọi chuyển động dùng cùng một nhịp nên trông liền mạch.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../app/theme.dart';

class GlassTab {
  const GlassTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Nhịp chuyển động chung của thanh tab: nhanh lúc đầu, chậm dần, không nảy.
const Duration _duration = Duration(milliseconds: 420);
const Curve _curve = Curves.easeOutQuint;

class GlassTabBar extends StatelessWidget {
  const GlassTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<GlassTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const double height = 64;
  static const double _inset = 6;

  static TextStyle get _labelStyle => TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: TichiColors.primary,
      );

  /// Bề rộng viên tab đang chọn: vừa biểu tượng và chữ, tối đa 42% thanh.
  double _selectedWidth(double total, String label) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: _labelStyle),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout();
    final wanted = 24 + 6 + painter.width + 30;
    return wanted.clamp(total / tabs.length, total * 0.42);
  }

  @override
  Widget build(BuildContext context) {
    final dark = TichiColors.dark;
    final bottom = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom > 0 ? bottom : 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(height / 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.35 : 0.10),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: Container(
              height: height,
              padding: const EdgeInsets.all(_inset),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(height / 2),
                // Lớp kính: trong mờ, sáng hơn ở mép trên như có ánh đèn.
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: dark
                      ? [
                          Colors.white.withValues(alpha: 0.14),
                          Colors.white.withValues(alpha: 0.06),
                        ]
                      : [
                          Colors.white.withValues(alpha: 0.88),
                          Colors.white.withValues(alpha: 0.64),
                        ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.16 : 0.75),
                ),
              ),
              child: LayoutBuilder(builder: (context, box) {
                final total = box.maxWidth;
                final selected =
                    _selectedWidth(total, tabs[selectedIndex].label);
                final other = (total - selected) / (tabs.length - 1);
                return Row(children: [
                  for (var i = 0; i < tabs.length; i++)
                    _TabButton(
                      key: Key('tab-$i'),
                      tab: tabs[i],
                      selected: i == selectedIndex,
                      width: i == selectedIndex ? selected : other,
                      labelStyle: _labelStyle,
                      onTap: () => onSelected(i),
                    ),
                ]);
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    super.key,
    required this.tab,
    required this.selected,
    required this.width,
    required this.labelStyle,
    required this.onTap,
  });

  final GlassTab tab;
  final bool selected;
  final double width;
  final TextStyle labelStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? TichiColors.primary : TichiColors.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: _duration,
          curve: _curve,
          width: width,
          height: double.infinity,
          // Viên tab đang chọn: chỉ một lớp nền nhạt, không viền.
          decoration: BoxDecoration(
            color: selected
                ? TichiColors.primarySoft
                    .withValues(alpha: TichiColors.dark ? 0.9 : 0.95)
                : TichiColors.primarySoft.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                        scale: Tween(begin: 0.85, end: 1.0).animate(animation),
                        child: child),
                  ),
                  child: Icon(selected ? tab.selectedIcon : tab.icon,
                      key: ValueKey(selected), size: 23, color: color),
                ),
                // Chữ chú thích: trượt ra khi được chọn, thu lại khi bỏ chọn.
                Flexible(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: selected ? 1 : 0),
                    duration: _duration,
                    curve: _curve,
                    builder: (context, t, child) => ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: t,
                        child: Opacity(
                          opacity: t,
                          child: Transform.translate(
                            offset: Offset(-8 * (1 - t), 0),
                            child: child,
                          ),
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        tab.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: labelStyle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
