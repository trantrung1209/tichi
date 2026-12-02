import 'package:flutter_test/flutter_test.dart';
import 'package:tichi/app/local_reminders.dart';
import 'package:tichi/app/reminders.dart';
import 'package:tichi/app/seasonal.dart';
import 'package:tichi/app/seed.dart';
import 'package:tichi/app/store.dart';
import 'package:tichi/core/finance/finance_core.dart';

void main() {
  late FinanceCore core;
  late AppStore store;

  setUp(() {
    core = FinanceCore.inMemory();
    seedIfEmpty(core);
    store = AppStore(core);
    Seasonal.decorationsOverride = false;
  });

  tearDown(() {
    Seasonal.clock = DateTime.now;
    Seasonal.decorationsOverride = null;
    core.close();
  });

  String cash() => store.spendingWallets().first.id;

  void fund(int amount) => store.addIncome(
      requestId: 'fund$amount',
      walletId: cash(),
      amountMinor: amount,
      date: '2026-12-01');

  group('Mùa lễ theo ngày', () {
    test('Noel 1–26/12, tổng kết 26/12–31/1, Tết sắp tới', () {
      expect(Seasonal.isChristmasPeriod(DateTime(2026, 12, 1)), isTrue);
      expect(Seasonal.isChristmasPeriod(DateTime(2026, 12, 27)), isFalse);
      expect(Seasonal.isYearReviewPeriod(DateTime(2026, 12, 26)), isTrue);
      expect(Seasonal.isYearReviewPeriod(DateTime(2027, 1, 20)), isTrue);
      expect(Seasonal.isYearReviewPeriod(DateTime(2027, 2, 1)), isFalse);
      expect(Seasonal.reviewYear(DateTime(2027, 1, 5)), 2026);
      expect(Seasonal.upcomingTetYear(DateTime(2026, 12, 2)), 2027);
      expect(Seasonal.upcomingTetYear(DateTime(2027, 1, 20)), 2027);
    });
  });

  group('Thử thách 25 ngày đón Noel', () {
    test('tham gia rồi mở hộp ngày 10: góp 10 × mức vào mục tiêu', () {
      Seasonal.clock = () => DateTime(2026, 12, 10, 9);
      fund(1000000);
      store.joinXmasChallenge(2000);
      final goal = store.xmasGoal!;
      expect(goal.targetMinor, 650000);
      expect(goal.targetDate, '2026-12-25');

      store.openXmasDay(10, fromWalletId: cash());
      expect(store.xmasOpenedDays, {10});
      expect(store.xmasGoal!.savedMinor, 20000);
      // Mở lại cùng ngày thì không góp thêm.
      store.openXmasDay(10, fromWalletId: cash());
      expect(store.xmasGoal!.savedMinor, 20000);
      // Mở bù ngày 3.
      store.openXmasDay(3, fromWalletId: cash());
      expect(store.xmasOpenedDays, {3, 10});
      expect(store.xmasGoal!.savedMinor, 26000);
    });

    test('không đủ tiền thì báo lỗi, không đánh dấu đã mở', () {
      Seasonal.clock = () => DateTime(2026, 12, 25);
      store.joinXmasChallenge(5000);
      expect(() => store.openXmasDay(25, fromWalletId: cash()),
          throwsA(isA<FinanceException>()));
      expect(store.xmasOpenedDays, isEmpty);
    });

    test('ví nhiều tiền nhất được chọn để góp', () {
      final bank = store.spendingWallets()[1];
      store.addIncome(
          requestId: 'b',
          walletId: bank.id,
          amountMinor: 900000,
          date: '2026-12-01');
      expect(store.richestWallet('VND')!.id, bank.id);
    });
  });

  group('Quỹ Tết', () {
    test('gợi ý từ 26/12, tạo xong thì thôi gợi ý', () {
      Seasonal.clock = () => DateTime(2026, 12, 20);
      expect(store.suggestTetFund, isFalse);
      Seasonal.clock = () => DateTime(2026, 12, 27);
      expect(store.suggestTetFund, isTrue);
      store.createTetFund();
      final goal = store.tetGoal!;
      expect(goal.targetDate, '2027-02-05');
      expect(store.suggestTetFund, isFalse);
    });

    test('bấm Ẩn thì không gợi ý nữa', () {
      Seasonal.clock = () => DateTime(2027, 1, 10);
      expect(store.suggestTetFund, isTrue);
      store.dismissTetFund();
      expect(store.suggestTetFund, isFalse);
    });
  });

  group('Tổng kết năm', () {
    test('cộng thu, chi, tiết kiệm và chuỗi góp dài nhất', () {
      Seasonal.clock = () => DateTime(2026, 12, 1);
      final food = store.categories('EXPENSE').first;
      store.addIncome(
          requestId: 'i',
          walletId: cash(),
          amountMinor: 5000000,
          date: '2026-03-01');
      store.addExpense(
          requestId: 'e',
          walletId: cash(),
          amountMinor: 200000,
          date: '2026-03-02',
          categoryId: food.id);
      store.joinXmasChallenge(1000);
      final goal = store.xmasGoal!.goalId;
      var n = 0;
      for (final day in ['2026-12-01', '2026-12-02', '2026-12-03', '2026-12-05']) {
        store.contribute(
            requestId: 'c${n++}',
            goalId: goal,
            fromWalletId: cash(),
            amountMinor: 10000,
            date: day);
      }
      final review = store.yearReview(2026);
      expect(review.incomeMinor, 5000000);
      expect(review.expenseMinor, 200000);
      expect(review.savedMinor, 40000);
      expect(review.longestSavingStreak, 3);
      expect(review.topCategory, food.name);
      expect(review.daysLogged, 6);
    });
  });

  group('Lịch thông báo đặt từng lần', () {
    test('hôm nay đã chi thì 7 lần nhắc bắt đầu từ mai', () {
      final times = upcomingReminderTimes(
          now: DateTime(2026, 12, 2, 9),
          repeat: ReminderRepeat.daily,
          hour: 20,
          minute: 0,
          skipCurrentPeriod: true,
          count: 7);
      expect(times.first, DateTime(2026, 12, 3, 20));
      expect(times.last, DateTime(2026, 12, 9, 20));
      expect(times, hasLength(7));
    });

    test('chưa chi thì nhắc ngay tối nay', () {
      final times = upcomingReminderTimes(
          now: DateTime(2026, 12, 2, 9),
          repeat: ReminderRepeat.daily,
          hour: 20,
          minute: 0,
          count: 3);
      expect(times.first, DateTime(2026, 12, 2, 20));
    });

    test('hằng tháng qua năm mới vẫn đúng', () {
      final times = upcomingReminderTimes(
          now: DateTime(2026, 11, 20),
          repeat: ReminderRepeat.monthly,
          hour: 20,
          minute: 0,
          monthDay: 5,
          count: 3);
      expect(times, [
        DateTime(2026, 12, 5, 20),
        DateTime(2027, 1, 5, 20),
        DateTime(2027, 2, 5, 20),
      ]);
    });
  });
}
