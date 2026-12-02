/// Ảnh đại diện: 12 con vật vẽ sẵn trong app, hoặc chữ cái đầu của tên.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/seasonal.dart';
import '../app/store.dart';
import '../app/theme.dart';
import '../core/l10n.dart';

/// Mã các avatar có sẵn, theo tên file trong assets/avatars/.
const List<String> avatarIds = [
  'piggy',
  'cat',
  'dog',
  'bunny',
  'bear',
  'panda',
  'fox',
  'owl',
  'frog',
  'chick',
  'koala',
  'penguin',
];

/// Ảnh avatar; trong mùa Noel dùng bản đội mũ.
String avatarAsset(String id) => Seasonal.decorations
    ? 'assets/avatars/xmas/$id.png'
    : 'assets/avatars/$id.png';

/// Avatar tròn của người dùng: hình con vật đã chọn, nếu chưa chọn thì chữ cái
/// đầu của tên trên nền xanh.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    required this.avatarId,
    this.size = 52,
  });

  final String? name;
  final String? avatarId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final id = avatarId;
    if (id != null && avatarIds.contains(id)) {
      return ClipOval(
        child: Image.asset(avatarAsset(id),
            width: size, height: size, fit: BoxFit.cover),
      );
    }
    final display = (name == null || name!.isEmpty) ? tr('Bạn', 'You') : name!;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: TichiColors.brand, shape: BoxShape.circle),
      child: Text(display.characters.first.toUpperCase(),
          style: TextStyle(
              fontSize: size * 0.42,
              fontWeight: FontWeight.w700,
              color: Colors.white)),
    );
  }
}

/// Bảng chọn avatar. Chọn xong thì lưu luôn.
Future<void> showAvatarPicker(BuildContext context) {
  final store = StoreScope.read(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final current = store.avatar;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('Chọn ảnh đại diện', 'Choose an avatar'),
                  style: TichiText.section, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                children: [
                  for (final id in avatarIds)
                    _AvatarChoice(
                      key: Key('avatar-$id'),
                      selected: id == current,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        store.setAvatar(id);
                        Navigator.of(context).pop();
                      },
                      child: Image.asset(avatarAsset(id), fit: BoxFit.cover),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                key: const Key('avatar-initial'),
                onPressed: () {
                  store.setAvatar(null);
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.text_fields_rounded),
                label: Text(tr('Dùng chữ cái đầu của tên', 'Use my initial')),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _AvatarChoice extends StatelessWidget {
  const _AvatarChoice({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
              color: selected ? TichiColors.primary : Colors.transparent,
              width: 3),
        ),
        child: ClipOval(child: child),
      ),
    );
  }
}
