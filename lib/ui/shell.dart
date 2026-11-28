/// Khung chính: thanh điều hướng dưới với 5 mục và nút thêm giao dịch.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/strings.dart';

import 'add_transaction_screen.dart';
import 'glass_tab_bar.dart';
import 'budgets_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'savings_screen.dart';
import 'transactions_screen.dart';
import '../core/l10n.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  DateTime? _lastBack;

  /// Hiệu ứng chuyển tab: tab mới hiện dần, trượt lên và phóng nhẹ từ 98,5%.
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
    value: 1,
  );
  late final Animation<double> _opacity =
      CurvedAnimation(parent: _fade, curve: Curves.easeOutCubic);
  late final Animation<Offset> _slide = Tween(
    begin: const Offset(0, 0.012),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _fade, curve: Curves.easeOutQuart));
  late final Animation<double> _scale = Tween(begin: 0.985, end: 1.0)
      .animate(CurvedAnimation(parent: _fade, curve: Curves.easeOutQuart));

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (index == _index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = index);
    _fade.forward(from: 0);
  }

  /// Nút quay lại ở màn hình chính: đang ở tab khác thì về Trang chủ; ở
  /// Trang chủ thì phải nhấn hai lần trong 2 giây mới thoát app.
  void _handleBack() {
    if (_index != 0) {
      _select(0);
      return;
    }
    final now = DateTime.now();
    final last = _lastBack;
    if (last != null && now.difference(last) < const Duration(seconds: 2)) {
      SystemNavigator.pop();
      return;
    }
    _lastBack = now;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(TichiStrings.pressBackAgain),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ));
  }

  @override
  Widget build(BuildContext context) {
    final showAddButton = _index == 0 || _index == 1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
      // Nội dung kéo dài xuống dưới thanh tab để lớp kính có thứ để làm mờ.
      extendBody: true,
      body: FadeTransition(
        opacity: _opacity,
        child: SlideTransition(
          position: _slide,
          child: ScaleTransition(
          scale: _scale,
          child: IndexedStack(
            index: _index,
            children: [
              HomeScreen(onSeeAllTransactions: () => _select(1)),
              const TransactionsScreen(),
              const BudgetsScreen(),
              const SavingsScreen(),
              const MoreScreen(),
            ],
          ),
          ),
        ),
      ),
      floatingActionButton: showAddButton
          ? FloatingActionButton(
              tooltip: tr('Thêm giao dịch', 'Add transaction'),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => const AddTransactionScreen()));
              },
              child: const Icon(Icons.add, size: 28),
            )
          : null,
      bottomNavigationBar: GlassTabBar(
        selectedIndex: _index,
        onSelected: _select,
        tabs: [
          GlassTab(
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
              label: tr('Trang chủ', 'Home')),
          GlassTab(
              icon: Icons.receipt_long_outlined,
              selectedIcon: Icons.receipt_long,
              label: tr('Giao dịch', 'Activity')),
          GlassTab(
              icon: Icons.pie_chart_outline,
              selectedIcon: Icons.pie_chart,
              label: tr('Ngân sách', 'Budgets')),
          GlassTab(
              icon: Icons.savings_outlined,
              selectedIcon: Icons.savings,
              label: tr('Tiết kiệm', 'Savings')),
          GlassTab(
              icon: Icons.more_horiz,
              selectedIcon: Icons.more_horiz,
              label: tr('Thêm', 'More')),
        ],
      ),
    ),
    );
  }
}
