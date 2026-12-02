/// Các thẻ mùa lễ trên Trang chủ: thử thách Noel, tổng kết năm, Quỹ Tết.
/// Mỗi thẻ tự ẩn khi hết mùa.
library;

import 'package:flutter/material.dart';

import '../app/seasonal.dart';
import '../app/store.dart';
import '../app/theme.dart';
import '../core/finance/finance_core.dart';
import '../core/l10n.dart';
import 'christmas_screen.dart';
import 'goal_form_screen.dart';
import 'widgets.dart';
import 'year_review_screen.dart';

const Color _red = Color(0xFFD7263D);

/// Danh sách thẻ mùa lễ cần hiện hôm nay (có thể rỗng).
List<Widget> seasonalCards(BuildContext context, AppStore store) {
  final now = Seasonal.now;
  final cards = <Widget>[];
  if (now.month == 12 && now.day <= 25) {
    final goal = store.xmasGoal;
    final opened = store.xmasOpenedDays.length;
    cards.add(_SeasonCard(
      key: const Key('xmas-banner'),
      icon: Icons.card_giftcard_rounded,
      iconColor: _red,
      title: tr('25 ngày để dành đón Noel', '25 days of saving to Christmas'),
      subtitle: goal == null
          ? tr('Mỗi ngày mở một hộp quà. Tham gia ngay!',
              'Open a gift box every day. Join now!')
          : (store.xmasOpenedDays.contains(now.day)
              ? tr('Hôm nay đã mở hộp quà · $opened/25',
                  'Today\'s box is open · $opened/25')
              : tr('Hộp quà hôm nay đang chờ bạn · $opened/25',
                  'Today\'s gift box is waiting · $opened/25')),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const ChristmasScreen())),
    ));
  }
  if (Seasonal.isYearReviewPeriod(now)) {
    final year = Seasonal.reviewYear(now);
    cards.add(_SeasonCard(
      key: const Key('review-banner'),
      icon: Icons.auto_awesome_rounded,
      iconColor: const Color(0xFFD6A84F),
      title: tr('Tichi $year của bạn', 'Your Tichi $year'),
      subtitle: tr('Xem lại một năm tích góp và lưu thành ảnh.',
          'Look back at your year and save it as an image.'),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => YearReviewScreen(year: year))),
    ));
  }
  if (store.suggestTetFund) {
    final year = Seasonal.upcomingTetYear(now);
    cards.add(_SeasonCard(
      key: const Key('tet-banner'),
      icon: Icons.local_florist_rounded,
      iconColor: _red,
      title: tr('Tạo Quỹ Tết $year', 'Start a Lunar New Year fund'),
      subtitle: tr('Để dành cho lì xì, quà biếu và vé về quê.',
          'Save for red envelopes, gifts and the trip home.'),
      onTap: () {
        try {
          final id = store.createTetFund();
          Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => GoalFormScreen(goalId: id)));
        } on FinanceException catch (error) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(friendlyError(error))));
        }
      },
      onClose: store.dismissTetFund,
    ));
  }
  return cards;
}

class _SeasonCard extends StatelessWidget {
  const _SeasonCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.onClose,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TichiText.section),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TichiText.caption),
                  ],
                ),
              ),
              if (onClose != null)
                IconButton(
                  tooltip: tr('Ẩn', 'Hide'),
                  onPressed: onClose,
                  icon: Icon(Icons.close_rounded,
                      size: 20, color: TichiColors.muted),
                )
              else
                Icon(Icons.chevron_right_rounded, color: TichiColors.muted),
            ]),
          ),
        ),
      ),
    );
  }
}
