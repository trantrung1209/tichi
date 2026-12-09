/// Danh sách giao dịch theo tháng, nhóm theo ngày. Chạm để sửa, vuốt sang
/// trái để xóa, có nút Hoàn tác.
library;

import 'package:flutter/material.dart';

import '../app/store.dart';
import '../app/theme.dart';
import '../core/finance/finance_core.dart';
import '../core/finance/money.dart';
import 'add_transaction_screen.dart';
import 'category_charts.dart';
import 'icons.dart';
import 'widgets.dart';
import '../core/l10n.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  void _shiftMonth(int delta) =>
      setState(() => _month = DateTime(_month.year, _month.month + delta));

  Future<bool> _delete(TransactionView tx) async {
    final store = StoreScope.read(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      store.deleteTransaction(tx.id);
    } on FinanceException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(error))));
      return false;
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(tr('Đã xóa giao dịch', 'Transaction deleted')),
        action: SnackBarAction(
          label: tr('Hoàn tác', 'Undo'),
          onPressed: () {
            try {
              store.restoreTransaction(tx.id);
            } on FinanceException catch (error) {
              messenger.showSnackBar(
                  SnackBar(content: Text(friendlyError(error))));
            }
          },
        ),
      ));
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final now = DateTime.now();
    final prefix = dateKey(_month).substring(0, 7);
    final totals = store.monthTotals(_month.year, _month.month);
    final items = store.transactions(monthPrefix: prefix);
    final base = store.baseCurrency;
    final isCurrentMonth = _month.year == now.year && _month.month == now.month;

    final groups = <String, List<TransactionView>>{};
    for (final tx in items) {
      groups.putIfAbsent(tx.date, () => []).add(tx);
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        children: [
          Text(tr('Giao dịch', 'Transactions'), style: TichiText.pageTitle),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: tr('Tháng trước', 'Previous month'),
                onPressed: () => _shiftMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  monthLabel(_month.year, _month.month),
                  textAlign: TextAlign.center,
                  style: TichiText.section,
                ),
              ),
              IconButton(
                tooltip: tr('Tháng sau', 'Next month'),
                onPressed: isCurrentMonth ? null : () => _shiftMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: _Total(
                      label: tr('Thu', 'Income'),
                      value: formatMinor(totals.incomeMinor, base,
                          showPlus: true),
                      color: TichiColors.primary,
                    ),
                  ),
                  Expanded(
                    child: _Total(
                      label: tr('Chi', 'Expense'),
                      value: formatMinor(-totals.expenseMinor, base),
                      color: TichiColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (items.isNotEmpty) ...[
            const SizedBox(height: 12),
            CategoryCharts(year: _month.year, month: _month.month),
          ],
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Column(
                children: [
                  const IconAvatar(icon: 'bills', color: 'stone', size: 64),
                  const SizedBox(height: 14),
                  Text(tr('Tháng này chưa có giao dịch', 'No transactions this month'),
                      style: TichiText.section),
                  const SizedBox(height: 4),
                  Text(
                      isCurrentMonth
                          ? tr('Bấm nút + để ghi khoản thu hoặc chi đầu tiên.', 'Tap + to add your first income or expense.')
                          : tr('Dùng mũi tên để xem tháng khác.', 'Use the arrows to see other months.'),
                      textAlign: TextAlign.center,
                      style: TichiText.caption),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
              child: Text(tr('Chạm để sửa, vuốt sang trái để xóa', 'Tap to edit, swipe left to delete'),
                  style: TichiText.label),
            ),
          for (final entry in groups.entries) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
              child: Text(dayLabel(entry.key, now),
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: TichiColors.muted)),
            ),
            GroupCard(children: [
              for (final tx in entry.value)
                Dismissible(
                  key: ValueKey(tx.id),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) => _delete(tx),
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 8),
                    child: Icon(Icons.delete_outline,
                        color: TichiColors.danger),
                  ),
                  child: InkWell(
                    key: ValueKey('tx-${tx.id}'),
                    onTap: () => openTransaction(context, tx),
                    child: TransactionTile(tx: tx),
                  ),
                ),
            ]),
          ],
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TichiText.label),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: TichiText.amount.copyWith(color: color)),
        ),
      ],
    );
  }
}
