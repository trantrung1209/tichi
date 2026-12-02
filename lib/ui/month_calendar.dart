/// Lịch tháng trên Trang chủ: mỗi ngày hiện tổng thu trừ chi của ngày đó.
/// Chạm vào một ngày để xem các giao dịch của ngày ấy.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/store.dart';
import '../app/theme.dart';
import '../core/finance/money.dart';
import '../core/l10n.dart';
import 'add_transaction_screen.dart';
import 'widgets.dart';

class MonthCalendar extends StatelessWidget {
  const MonthCalendar({super.key, required this.now});

  final DateTime now;

  static List<String> get _weekdays => L10n.en
      ? const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
      : const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final currency = store.baseCurrency;
    final net = store.dailyNet(now.year, now.month);
    final gifts =
        now.month == 12 ? store.xmasOpenedDays : const <int>{};
    final first = DateTime(now.year, now.month, 1);
    final days = DateTime(now.year, now.month + 1, 0).day;
    final lead = first.weekday - 1; // Ô trống trước ngày 1 (tuần bắt đầu thứ Hai).
    final rows = ((lead + days) / 7).ceil();

    return Card(
      key: const Key('month-calendar'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(children: [
              Expanded(
                child: Text(
                    tr('Thu chi từng ngày', 'Daily net'),
                    style: TichiText.section),
              ),
              Text(monthLabel(now.year, now.month), style: TichiText.caption),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            for (final w in _weekdays)
              Expanded(
                child: Text(w,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: TichiColors.muted)),
              ),
          ]),
          const SizedBox(height: 6),
          for (var r = 0; r < rows; r++)
            Row(children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: Builder(builder: (context) {
                    final day = r * 7 + c - lead + 1;
                    if (day < 1 || day > days) return const SizedBox(height: 52);
                    return _DayCell(
                      day: day,
                      net: net[day],
                      currency: currency,
                      isToday: day == now.day,
                      gift: gifts.contains(day),
                      isFuture: day > now.day,
                      onTap: net[day] == null
                          ? null
                          : () => _showDay(context,
                              DateTime(now.year, now.month, day), net[day]!),
                    );
                  }),
                ),
            ]),
        ]),
      ),
    );
  }

  void _showDay(BuildContext context, DateTime day, int total) {
    HapticFeedback.selectionClick();
    final store = StoreScope.read(context);
    final key = dateKey(day);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) {
        final txs = store
            .transactions(monthPrefix: key.substring(0, 7))
            .where((tx) => tx.date == key)
            .toList();
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheet).height * 0.7),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Row(children: [
                  Expanded(
                    child: Text(dayLabel(key, DateTime.now()),
                        style: TichiText.section),
                  ),
                  Text(
                    formatMinor(total, store.baseCurrency, showPlus: true),
                    key: const Key('day-total'),
                    style: TichiText.amount.copyWith(
                        color: total >= 0
                            ? TichiColors.primary
                            : TichiColors.ink),
                  ),
                ]),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    GroupCard(children: [
                      for (final tx in txs)
                        InkWell(
                          onTap: () {
                            Navigator.of(sheet).pop();
                            openTransaction(context, tx);
                          },
                          child: TransactionTile(tx: tx),
                        ),
                    ]),
                  ],
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.net,
    required this.currency,
    required this.isToday,
    required this.isFuture,
    required this.onTap,
    this.gift = false,
  });

  /// Ngày đã mở hộp quà của thử thách Noel.
  final bool gift;

  final int day;
  final int? net;
  final String currency;
  final bool isToday;
  final bool isFuture;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final value = net;
    final Color amountColor = value == null
        ? Colors.transparent
        : (value > 0
            ? TichiColors.primary
            : (value < 0 ? TichiColors.ink : TichiColors.muted));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Stack(children: [
        Container(
        key: Key('day-$day'),
        height: 52,
        margin: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: value == null
              ? null
              : (value > 0
                  ? TichiColors.primarySoft
                  : TichiColors.background),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: isToday
                  ? BoxDecoration(
                      color: TichiColors.brand, shape: BoxShape.circle)
                  : null,
              child: Text(
                '$day',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                  color: isToday
                      ? Colors.white
                      : (isFuture ? TichiColors.line : TichiColors.ink),
                ),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 14,
              child: value == null
                  ? null
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        compactAmount(value, currency),
                        style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: amountColor,
                            fontFeatures: const [
                              FontFeature.tabularFigures()
                            ]),
                      ),
                    ),
            ),
          ],
        ),
      ),
        if (gift)
          const Positioned(
            top: 2,
            right: 3,
            child: Icon(Icons.card_giftcard_rounded,
                size: 11, color: Color(0xFFD7263D)),
          ),
      ]),
    );
  }
}
