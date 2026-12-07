import 'package:flutter_test/flutter_test.dart';
import 'package:roulette/folder_screen.dart';
import 'package:roulette/history_screen.dart';
import 'package:roulette/store.dart';

void main() {
  test('불은 몇 바퀴를 돌고 정확히 뽑힌 칸에서 멈춘다', () {
    for (var n = 2; n <= maxItems; n++) {
      for (var from = 0; from < n; from++) {
        for (var target = 0; target < n; target++) {
          final steps = stepsTo(from, target, n);
          expect((from + steps) % n, target);
          expect(steps, greaterThanOrEqualTo(n * 3));
        }
      }
    }
  });

  test('폴더·후보·기록은 저장했다 다시 읽어도 같다', () {
    final at = DateTime(2026, 12, 7, 19, 42);
    final saved = Store.encode([
      Folder('1', '저녁식사', ['김치찌개', '초밥'], [Pick('초밥', at)]),
    ]);
    final f = Store.decode(saved).single;
    expect(f.name, '저녁식사');
    expect(f.items, ['김치찌개', '초밥']);
    expect(f.picks.single.name, '초밥');
    expect(f.picks.single.at, at);
    expect(Store.decode(null), isEmpty);
  });

  test('기록 날짜와 시각을 한국어로 쓴다', () {
    final now = DateTime(2026, 12, 7, 21);
    expect(dayLabel(DateTime(2026, 12, 7, 9), now), '오늘');
    expect(dayLabel(DateTime(2026, 12, 6, 23), now), '어제');
    expect(dayLabel(DateTime(2026, 12, 3), now), '12월 3일 목요일');
    expect(dayLabel(DateTime(2025, 1, 1), now), '2025년 1월 1일 수요일');
    expect(timeLabel(DateTime(2026, 12, 7, 0, 5)), '오전 12:05');
    expect(timeLabel(DateTime(2026, 12, 7, 19, 42)), '오후 7:42');
  });
}
