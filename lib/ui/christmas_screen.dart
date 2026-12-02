/// Thử thách "25 ngày để dành đón Noel": ngày thứ n để dành n × mức đã
/// chọn. Mỗi ngày mở một hộp quà; đủ 25 hộp thì bung pháo giấy.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/seasonal.dart';
import '../app/store.dart';
import '../app/theme.dart';
import '../core/finance/finance_core.dart';
import '../core/finance/money.dart';
import '../core/l10n.dart';
import '../core/savings/savings_center.dart' show GoalProgress;
import 'snowfall.dart';
import 'widgets.dart';

const Color _red = Color(0xFFD7263D);

class ChristmasScreen extends StatefulWidget {
  const ChristmasScreen({super.key});

  @override
  State<ChristmasScreen> createState() => _ChristmasScreenState();
}

class _ChristmasScreenState extends State<ChristmasScreen> {
  int? _step;
  int _confetti = 0;

  void _snack(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  void _join(AppStore store) {
    final step = _step ?? store.xmasSteps.first;
    try {
      store.joinXmasChallenge(step);
      HapticFeedback.mediumImpact();
    } on FinanceException catch (error) {
      _snack(friendlyError(error));
    }
  }

  Future<void> _open(AppStore store, int day) async {
    final amount = day * store.xmasStep;
    final currency = store.xmasGoal?.currencyCode ?? store.baseCurrency;
    final wallet = store.richestWallet(currency);
    if (wallet == null) {
      _snack(tr('Chưa có ví chi tiêu nào.', 'You have no spending wallet yet.'));
      return;
    }
    final ok = await confirmAction(
      context,
      title: tr('Mở hộp quà ngày $day?', 'Open gift box $day?'),
      message: tr(
          'Chuyển ${formatMinor(amount, currency)} từ ${wallet.name} vào mục tiêu Quà Noel.',
          'Move ${formatMinor(amount, currency)} from ${wallet.name} to your Christmas gift goal.'),
      confirmLabel: tr('Để dành', 'Save it'),
    );
    if (!ok || !mounted) return;
    try {
      store.openXmasDay(day, fromWalletId: wallet.id);
    } on FinanceException catch (error) {
      _snack(friendlyError(error));
      return;
    }
    HapticFeedback.mediumImpact();
    if (store.xmasOpenedDays.length == 25) {
      setState(() => _confetti++);
      _snack(tr('Bạn đã mở đủ 25 hộp quà. Giáng sinh vui vẻ!',
          'All 25 gift boxes opened. Merry Christmas!'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final goal = store.xmasGoal;
    final now = Seasonal.now;
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('25 ngày đón Noel', '25 days to Christmas'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      ),
      body: Stack(children: [
        const Positioned.fill(child: SnowLayer(flakes: 26)),
        SafeArea(
          child: goal == null
              ? _Intro(
                  steps: store.xmasSteps,
                  currency: store.baseCurrency,
                  selected: _step ?? store.xmasSteps.first,
                  canJoin: now.month == 12 && now.day <= 25,
                  onSelect: (step) => setState(() => _step = step),
                  onJoin: () => _join(store),
                )
              : _Board(
                  goal: goal,
                  step: store.xmasStep,
                  opened: store.xmasOpenedDays,
                  today: now.month == 12 ? now.day : 0,
                  onOpen: (day) => _open(store, day),
                ),
        ),
        if (_confetti > 0)
          Positioned.fill(child: ConfettiBurst(key: ValueKey(_confetti))),
      ]),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({
    required this.steps,
    required this.currency,
    required this.selected,
    required this.canJoin,
    required this.onSelect,
    required this.onJoin,
  });

  final List<int> steps;
  final String currency;
  final int selected;
  final bool canJoin;
  final ValueChanged<int> onSelect;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        const Icon(Icons.card_giftcard_rounded, size: 72, color: _red),
        const SizedBox(height: 12),
        Text(
          tr('Mỗi ngày một hộp quà', 'One gift box a day'),
          textAlign: TextAlign.center,
          style: TichiText.pageTitle,
        ),
        const SizedBox(height: 8),
        Text(
          tr('Từ 1 tới 25/12, ngày thứ n bạn để dành n phần. Mở được hộp nào '
              'thì mở, ngày lỡ có thể mở bù sau. Đủ 25 hộp là có một món '
              'quà Noel tự tay tích góp.',
              'From Dec 1 to 25, on day n you save n steps. Open the boxes '
                  'you can; missed days can be opened later. 25 boxes make '
                  'a Christmas gift you saved up yourself.'),
          textAlign: TextAlign.center,
          style: TichiText.caption,
        ),
        const SizedBox(height: 20),
        for (final step in steps)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                    color: step == selected
                        ? TichiColors.primary
                        : Colors.transparent,
                    width: 2),
              ),
              child: InkWell(
                key: Key('xmas-step-$step'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => onSelect(step),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    Expanded(
                      child: Text(
                        tr('Mỗi phần ${formatMinor(step, currency)}',
                            '${formatMinor(step, currency)} per step'),
                        style: TichiText.section,
                      ),
                    ),
                    Text(formatMinor(325 * step, currency),
                        style: TichiText.amount
                            .copyWith(color: TichiColors.primary)),
                  ]),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        FilledButton(
          key: const Key('xmas-join'),
          onPressed: canJoin ? onJoin : null,
          child: Text(canJoin
              ? tr('Tham gia thử thách', 'Join the challenge')
              : tr('Thử thách đã kết thúc', 'The challenge has ended')),
        ),
      ],
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({
    required this.goal,
    required this.step,
    required this.opened,
    required this.today,
    required this.onOpen,
  });

  final GoalProgress goal;
  final int step;
  final Set<int> opened;
  final int today;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final currency = goal.currencyCode;
    final saved = opened.fold<int>(0, (sum, d) => sum + d * step);
    final total = 325 * step;
    final daysLeft = today == 0 ? 0 : (25 - today).clamp(0, 25);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Đã mở ${opened.length}/25 hộp',
                      '${opened.length}/25 boxes opened'),
                  key: const Key('xmas-progress'),
                  style: TichiText.section,
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatMinor(saved, currency)} / ${formatMinor(total, currency)}',
                  style: TichiText.amount,
                ),
                const SizedBox(height: 10),
                ProgressBar(percent: total == 0 ? 0 : saved * 100 ~/ total),
                const SizedBox(height: 8),
                Text(
                  daysLeft > 0
                      ? tr('Còn $daysLeft ngày nữa là Noel',
                          '$daysLeft days until Christmas')
                      : tr('Giáng sinh vui vẻ!', 'Merry Christmas!'),
                  style: TichiText.caption,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          children: [
            for (var day = 1; day <= 25; day++)
              _GiftBox(
                day: day,
                amount: formatMinor(day * step, currency),
                opened: opened.contains(day),
                isToday: day == today,
                locked: day > today,
                onTap: () => onOpen(day),
              ),
          ],
        ),
      ],
    );
  }
}

class _GiftBox extends StatelessWidget {
  const _GiftBox({
    required this.day,
    required this.amount,
    required this.opened,
    required this.isToday,
    required this.locked,
    required this.onTap,
  });

  final int day;
  final String amount;
  final bool opened;
  final bool isToday;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color background = opened
        ? TichiColors.primarySoft
        : (locked ? TichiColors.track : TichiColors.surface);
    return Semantics(
      button: !opened && !locked,
      label: tr('Ngày $day, $amount', 'Day $day, $amount'),
      child: GestureDetector(
        key: Key('gift-$day'),
        onTap: (opened || locked) ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isToday && !opened ? const Color(0xFFD6A84F) : TichiColors.line,
              width: isToday && !opened ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Icon(
                  opened
                      ? Icons.check_circle_rounded
                      : (locked
                          ? Icons.lock_outline_rounded
                          : Icons.card_giftcard_rounded),
                  key: ValueKey(opened),
                  size: 22,
                  color: opened
                      ? TichiColors.primary
                      : (locked ? TichiColors.muted : _red),
                ),
              ),
              const SizedBox(height: 2),
              Text('$day',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: TichiColors.ink)),
            ],
          ),
        ),
      ),
    );
  }
}
