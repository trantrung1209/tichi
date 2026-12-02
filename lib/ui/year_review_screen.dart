/// Tổng kết năm: một thẻ đẹp với các con số của năm, lưu thành ảnh để chia
/// sẻ. Mọi số liệu tính ngay trên máy.
library;

import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../app/store.dart';
import '../core/finance/money.dart';
import '../core/l10n.dart';
import 'avatar.dart';
import 'brand.dart';

class YearReviewScreen extends StatefulWidget {
  const YearReviewScreen({super.key, required this.year});

  final int year;

  @override
  State<YearReviewScreen> createState() => _YearReviewScreenState();
}

class _YearReviewScreenState extends State<YearReviewScreen> {
  final _card = GlobalKey();
  bool _saving = false;

  Future<void> _saveImage() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      final boundary =
          _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final saved = await FilePicker.saveFile(
        dialogTitle: tr('Lưu ảnh tổng kết', 'Save your year in review'),
        fileName: 'tichi-${widget.year}.png',
        bytes: data!.buffer.asUint8List(),
      );
      if (saved != null) {
        messenger.showSnackBar(SnackBar(
            content: Text(tr('Đã lưu ảnh. Khoe với bạn bè nhé!',
                'Image saved. Share it with your friends!'))));
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(
          content:
              Text(tr('Không lưu được ảnh.', 'Couldn\'t save the image.'))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final review = store.yearReview(widget.year);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Tổng kết ${widget.year}', '${widget.year} in review'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            RepaintBoundary(
              key: _card,
              child: _ReviewCard(
                  review: review,
                  name: store.userName,
                  avatarId: store.avatar),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('save-review'),
              onPressed: _saving ? null : _saveImage,
              icon: const Icon(Icons.download_rounded),
              label: Text(tr('Lưu thành ảnh', 'Save as image')),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(
      {required this.review, required this.name, required this.avatarId});

  final YearReview review;
  final String? name;
  final String? avatarId;

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    const soft = Color(0xFFCFE3DA);
    const gold = Color(0xFFD6A84F);
    final c = review.currency;
    Widget stat(String label, String value, {Key? key}) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(children: [
            Expanded(
                child: Text(label,
                    style: const TextStyle(fontSize: 13.5, color: soft))),
            Text(value,
                key: key,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: white,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ]),
        );
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B4F3F), Color(0xFF13664F)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            UserAvatar(name: name, avatarId: avatarId, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tr('Tichi ${review.year} của', 'Tichi ${review.year} of'),
                      style: const TextStyle(fontSize: 13, color: soft)),
                  Text(name ?? tr('bạn', 'you'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: white)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 22),
          Text(tr('Bạn đã để dành', 'You saved'),
              style: const TextStyle(fontSize: 14, color: soft)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMinor(review.savedMinor, c),
              key: const Key('review-saved'),
              style: const TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: gold,
                  fontFeatures: [FontFeature.tabularFigures()]),
            ),
          ),
          const SizedBox(height: 18),
          const Divider(color: Color(0x33FFFFFF)),
          const SizedBox(height: 14),
          stat(tr('Ngày có ghi chép', 'Days with entries'),
              '${review.daysLogged}'),
          stat(tr('Chuỗi tiết kiệm dài nhất', 'Longest saving streak'),
              tr('${review.longestSavingStreak} ngày',
                  '${review.longestSavingStreak} days')),
          stat(tr('Tổng thu', 'Total income'),
              formatMinor(review.incomeMinor, c)),
          stat(tr('Tổng chi', 'Total spent'),
              formatMinor(review.expenseMinor, c)),
          if (review.topCategory != null)
            stat(tr('Chi nhiều nhất', 'Top spending'),
                '${review.topCategory}'),
          const SizedBox(height: 6),
          Row(children: [
            const TichiAppIcon(size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: Text(tr('Tích từng chút, thành điều lớn.', 'Little by little, it adds up.'),
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                      color: soft)),
            ),
          ]),
        ],
      ),
    );
  }
}
