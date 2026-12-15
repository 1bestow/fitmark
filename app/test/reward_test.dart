import 'package:flutter_test/flutter_test.dart';
import 'package:fitmark_app/core/reward.dart';

void main() {
  group('定价：票 = 天', () {
    test('300 元 / 月可支配 5000 约两周', () {
      expect(suggestedTickets(300, 5000), 15);
    });

    test('小额涨得快：奶茶 4 票、炸鸡 5 票', () {
      expect(suggestedTickets(15, 5000), 4);
      expect(suggestedTickets(30, 5000), 5);
    });

    test('收入越低同样金额要攒更久', () {
      expect(suggestedTickets(300, 3000), greaterThan(suggestedTickets(300, 5000)));
      expect(suggestedTickets(300, 10000), lessThan(suggestedTickets(300, 5000)));
    });

    test('夹在 3..120', () {
      expect(suggestedTickets(1, 5000), 3);
      expect(suggestedTickets(100000, 5000), 120);
    });
  });

  group('生活票', () {
    test('同尺度折算：100 元 / 5000 = 20 票', () {
      expect(lifeTicketsForAmount(100, 5000), 20);
      expect(lifeTicketsForAmount(250, 5000), 50);
    });

    test('软上限：一笔最多记到剩余前 1 票', () {
      expect(capLifeEntry(20, 5), 4);
      expect(capLifeEntry(3, 5), 3);
      expect(capLifeEntry(5, 1), 0);
      expect(capLifeEntry(5, 0), 0);
    });
  });

  test('里程碑切 5 段', () {
    expect(milestonesFor(15), [3, 6, 9, 12, 15]);
    expect(milestonesFor(60), [12, 24, 36, 48, 60]);
  });

  test('计票：每个有记录的日子 1 票，含首尾', () {
    final start = DateTime(2026, 12, 8);
    final today = DateTime(2026, 12, 12);
    final qualified = <DateTime>{
      DateTime(2026, 12, 8),
      DateTime(2026, 12, 10),
      DateTime(2026, 12, 12),
    };
    final n = countQualifiedDays(
      start: start,
      today: today,
      qualified: (d) => qualified.contains(d),
    );
    expect(n, 3);
  });

  test('任何一项记录都算当天入账', () {
    expect(dayQualified(intake: 0, burn: 0, hasWeight: false), false);
    expect(dayQualified(intake: 120, burn: 0, hasWeight: false), true);
    expect(dayQualified(intake: 0, burn: 90, hasWeight: false), true);
    expect(dayQualified(intake: 0, burn: 0, hasWeight: true), true);
  });
}
