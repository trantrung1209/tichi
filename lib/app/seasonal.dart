/// Các mùa lễ trong năm: Noel (1–26/12), tổng kết năm (26/12–31/1) và Tết.
/// Mọi chỗ trong app hỏi "đang là mùa gì" đều qua đây, nên kiểm thử chỉ cần
/// đặt [clock] là thử được mọi ngày.
library;

class Seasonal {
  /// Đồng hồ dùng cho mùa lễ. Kiểm thử đặt một ngày cố định.
  static DateTime Function() clock = DateTime.now;

  /// Kiểm thử đặt false để tắt tuyết rơi (hiệu ứng chạy mãi không dừng).
  static bool? decorationsOverride;

  /// Người dùng bật/tắt trang trí Noel trong mục Thêm → Giao diện.
  static bool userEnabled = true;

  static DateTime get now => clock();

  /// 1 tới 26 tháng 12: thời gian có thử thách và trang trí Noel.
  static bool isChristmasPeriod([DateTime? day]) {
    final d = day ?? now;
    return d.month == 12 && d.day <= 26;
  }

  /// Tuyết, mũ Noel trên avatar và logo.
  static bool get decorations =>
      decorationsOverride ?? (userEnabled && isChristmasPeriod());

  /// 26/12 tới hết tháng 1: xem lại tổng kết năm vừa qua.
  static bool isYearReviewPeriod([DateTime? day]) {
    final d = day ?? now;
    return (d.month == 12 && d.day >= 26) || d.month == 1;
  }

  /// Năm được tổng kết: tháng 1 thì là năm trước.
  static int reviewYear([DateTime? day]) {
    final d = day ?? now;
    return d.month == 1 ? d.year - 1 : d.year;
  }

  /// Ngày mùng 1 Tết Nguyên đán theo năm dương lịch.
  static const Map<int, String> lunarNewYear = {
    2027: '2027-02-06',
    2028: '2028-01-26',
  };

  /// Năm của cái Tết sắp tới (Tết rơi vào tháng 1 hoặc 2).
  static int upcomingTetYear([DateTime? day]) {
    final d = day ?? now;
    final thisYear = lunarNewYear[d.year];
    if (thisYear != null && !DateTime.parse(thisYear).isBefore(d)) {
      return d.year;
    }
    return d.year + 1;
  }
}
