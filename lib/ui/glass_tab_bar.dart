/// Thanh tab nổi dạng kính: làm mờ nền phía sau, viền sáng mảnh, viên chọn
/// trượt như giọt nước (mép đi trước chạy nhanh, mép sau theo chậm hơn nên
/// viên giãn ra rồi co lại).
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

class GlassTabBar extends StatefulWidget {
  const GlassTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<GlassTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const double height = 66;

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar> {
  late int _previous = widget.selectedIndex;

  @override
  void didUpdateWidget(GlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _previous = oldWidget.selectedIndex;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = TichiColors.dark;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final count = widget.tabs.length;
    final index = widget.selectedIndex;
    final movingRight = index >= _previous;
    const lead = Duration(milliseconds: 260);
    const trail = Duration(milliseconds: 440);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom > 0 ? bottom : 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(33),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.35 : 0.10),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(33),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              height: GlassTabBar.height,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(33),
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
                          Colors.white.withValues(alpha: 0.86),
                          Colors.white.withValues(alpha: 0.62),
                        ],
                ),
                border: Border.all(
                  color: Colors.white.withValues(alpha: dark ? 0.16 : 0.75),
                ),
              ),
              child: LayoutBuilder(builder: (context, box) {
                final slot = box.maxWidth / count;
                final left = slot * index + 6;
                final right = box.maxWidth - slot * (index + 1) + 6;
                return Stack(children: [
                  // Viên chọn: mép phía trước tới trước, mép sau theo sau.
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: left),
                    duration: movingRight ? trail : lead,
                    curve: Curves.easeOutBack,
                    builder: (context, l, _) => TweenAnimationBuilder<double>(
                      tween: Tween(end: right),
                      duration: movingRight ? lead : trail,
                      curve: Curves.easeOutBack,
                      builder: (context, r, _) => Positioned(
                        left: l,
                        right: r,
                        top: 6,
                        bottom: 6,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(27),
                            color: TichiColors.primarySoft
                                .withValues(alpha: dark ? 0.85 : 0.9),
                            border: Border.all(
                              color: Colors.white
                                  .withValues(alpha: dark ? 0.10 : 0.8),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Row(children: [
                    for (var i = 0; i < count; i++)
                      Expanded(
                        child: _TabButton(
                          key: Key('tab-$i'),
                          tab: widget.tabs[i],
                          selected: i == index,
                          onTap: () => widget.onSelected(i),
                        ),
                      ),
                  ]),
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
    required this.onTap,
  });

  final GlassTab tab;
  final bool selected;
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: selected ? 1.12 : 1,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) =>
                    FadeTransition(opacity: animation, child: child),
                child: Icon(selected ? tab.selectedIcon : tab.icon,
                    key: ValueKey(selected), size: 24, color: color),
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: TextStyle(
                fontFamily: 'BeVietnamPro',
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
              child: Text(tab.label,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}
