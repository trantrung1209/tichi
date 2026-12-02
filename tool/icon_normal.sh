#!/bin/sh
# Trả biểu tượng app về bản thường (không mũ Noel). Chạy từ thư mục dự án:
#   sh tool/icon_normal.sh
set -e
B=assets/brand/normal_icon
cp $B/ios/*.png ios/Runner/Assets.xcassets/AppIcon.appiconset/
for d in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  cp $B/android/mipmap-$d/*.png android/app/src/main/res/mipmap-$d/
done
echo "Đã trả biểu tượng Tichi về bản thường."
