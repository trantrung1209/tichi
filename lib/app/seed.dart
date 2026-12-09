/// Dữ liệu mặc định cho lần mở app đầu tiên.
library;

import '../core/finance/finance_core.dart';

/// (tên tiếng Việt, tên tiếng Anh, biểu tượng, màu)
const _expenseCategories = [
  ('Ăn uống', 'Food & drinks', 'food', 'orange'),
  ('Di chuyển', 'Transport', 'transport', 'blue'),
  ('Mua sắm', 'Shopping', 'shopping', 'pink'),
  ('Nhà ở', 'Housing', 'home', 'teal'),
  ('Hóa đơn', 'Bills', 'bills', 'purple'),
  ('Sức khỏe', 'Health', 'health', 'red'),
  ('Giải trí', 'Entertainment', 'entertainment', 'gold'),
  ('Khác', 'Other', 'more', 'stone'),
];

const _incomeCategories = [
  ('Lương', 'Salary', 'salary', 'green'),
  ('Thưởng', 'Bonus', 'bonus', 'gold'),
  ('Kinh doanh', 'Business', 'business', 'blue'),
  ('Khác', 'Other', 'more', 'stone'),
];

/// Tạo ví và danh mục mặc định nếu cơ sở dữ liệu chưa có ví nào. Số dư đầu
/// là 0; người dùng sửa số dư đầu khi tạo ví mới, hoặc ghi khoản thu.
///
/// [english]: tên ví và danh mục bằng tiếng Anh. [currency]: loại tiền của
/// các ví mặc định và loại tiền hiển thị (VND hoặc USD).
void seedIfEmpty(FinanceCore core,
    {bool english = false, String currency = 'VND'}) {
  if (core.wallets(includeArchived: true).isNotEmpty) return;
  String name(String vi, String en) => english ? en : vi;
  core.runInTransaction(() {
    core.createWallet(
        name: name('Tiền mặt', 'Cash'), type: 'CASH', currencyCode: currency);
    core.createWallet(
        name: name('Ngân hàng', 'Bank'), type: 'BANK', currencyCode: currency);
    core.createWallet(
        name: name('Ví tiết kiệm', 'Savings'),
        type: 'SAVINGS',
        currencyCode: currency);
    for (final (vi, en, icon, color) in _expenseCategories) {
      core.createCategory(
          name: name(vi, en), type: 'EXPENSE', icon: icon, color: color);
    }
    for (final (vi, en, icon, color) in _incomeCategories) {
      core.createCategory(
          name: name(vi, en), type: 'INCOME', icon: icon, color: color);
    }
    core.setSetting('base_currency', currency);
  });
}

/// (loại ví, tên tiếng Việt, tên tiếng Anh) của các ví mặc định.
const _defaultWallets = [
  ('CASH', 'Tiền mặt', 'Cash'),
  ('BANK', 'Ngân hàng', 'Bank'),
  ('SAVINGS', 'Ví tiết kiệm', 'Savings'),
];

/// Dịch lại tên các ví và danh mục mặc định sang ngôn ngữ đang dùng. Chỉ đổi
/// những cái còn nguyên tên mặc định của ngôn ngữ kia; tên người dùng tự đặt
/// giữ nguyên. Trả về true nếu có đổi.
bool localizeDefaultNames(FinanceCore core, {required bool english}) {
  var changed = false;
  void rename(String table, String typeColumn, String type, String vi,
      String en) {
    final from = english ? vi : en;
    final to = english ? en : vi;
    final rows = core.db.select(
        'SELECT id FROM $table WHERE $typeColumn = ? AND name = ?',
        [type, from]);
    for (final row in rows) {
      core.db.execute(
          'UPDATE $table SET name = ? WHERE id = ?', [to, row['id']]);
      changed = true;
    }
  }

  core.runInTransaction(() {
    for (final (type, vi, en) in _defaultWallets) {
      rename('wallets', 'type', type, vi, en);
    }
    for (final (vi, en, _, _) in _expenseCategories) {
      rename('categories', 'type', 'EXPENSE', vi, en);
    }
    for (final (vi, en, _, _) in _incomeCategories) {
      rename('categories', 'type', 'INCOME', vi, en);
    }
  });
  return changed;
}
