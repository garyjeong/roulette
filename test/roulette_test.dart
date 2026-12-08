import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:roulette/history_screen.dart';
import 'package:roulette/main.dart';
import 'package:roulette/store.dart';
import 'package:roulette/wheel.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('후보 수마다 칸과 핀 수', () {
    expect([for (var n = 2; n <= maxItems; n++) slotCount(n)], [8, 6, 8, 5, 6, 7, 8, 9, 10, 11, 12]);
    expect([for (var n = 2; n <= maxItems; n++) pinCount(n)], [16, 18, 16, 15, 18, 14, 16, 18, 20, 22, 24]);
  });

  test('판은 미리 뽑은 후보의 칸에, 칸 경계에서 4° 넘게 떨어져 선다', () {
    final rng = Random(1);
    for (var n = 2; n <= maxItems; n++) {
      final slots = slotCount(n), w = 360 / slots;
      for (final dir in [1, -1]) {
        var from = rng.nextDouble() * 720 - 360;
        for (var k = 0; k < 3000; k++) {
          final speed = k.isEven ? 0.0 : 200 + rng.nextDouble() * 1400;
          final plan = SpinPlan.make(rng, n, from, dir: dir, speed: speed);
          expect(plan.slot % n, plan.winner);
          for (final a in [plan.peak, plan.rest]) {
            expect(slotAt(a, slots), plan.slot);
            final inSlot = (-a) % 360 - plan.slot * w;
            expect(min(inSlot, w - inSlot), greaterThan(4));
          }
          expect((plan.peak - from).abs() / 360, inInclusiveRange(4, 6)); // 4~5바퀴 + 남은 각도
          expect(plan.angleAt(0), from);
          expect(plan.angleAt(plan.dur), closeTo(plan.peak, 1e-6));
          expect(plan.angleAt(plan.end), plan.rest);
          expect(plan.dur, inInclusiveRange(4.6, 5.2));
          // 도는 동안 뒤로 가지 않는다.
          var last = from, forward = true;
          for (var t = 0.0; t <= plan.dur; t += 0.02) {
            final a = plan.angleAt(t);
            forward &= dir * (a - last) >= -1e-9;
            last = a;
          }
          expect(forward, isTrue);
          from = plan.rest;
        }
      }
    }
  });

  test('모든 후보가 같은 확률로 뽑힌다 (후보 수마다 10만 번, 카이제곱 0.1%)', () {
    const critical = [10.83, 13.82, 16.27, 18.47, 20.52, 22.46, 24.32, 26.12, 27.88, 29.59, 31.26]; // 자유도 1~11
    final rng = Random(7);
    for (var n = 2; n <= maxItems; n++) {
      final counts = List.filled(n, 0);
      for (var k = 0; k < 100000; k++) {
        counts[SpinPlan.make(rng, n, 0).winner]++;
      }
      final e = 100000 / n;
      final chi = counts.fold(0.0, (s, c) => s + (c - e) * (c - e) / e);
      expect(chi, lessThan(critical[n - 2]), reason: '후보 $n개: $counts');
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

  testWidgets('돌리기를 누르면 판이 돌다 서고, 뽑힌 후보가 기록에 한 번 남는다', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await store.load();
    final f = store.addFolder('저녁');
    for (final name in ['김치찌개', '초밥', '파스타']) {
      store.addItem(f, name);
    }
    await tester.pumpWidget(const RouletteApp());
    await tester.tap(find.text('저녁'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('돌리기'));
    await tester.pump();
    expect(find.text('돌리는 중'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(f.picks, isEmpty); // 아직 도는 중
    await tester.pump(const Duration(seconds: 4));
    expect(f.picks, hasLength(1)); // 서는 순간 저장
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('뽑혔어요'), findsOneWidget);
    expect(find.text('다시 돌리기'), findsOneWidget);
    expect(f.items, contains(f.picks.single.name));
    expect(store.soundOn, isTrue); // 소리는 처음부터 켜짐
  });
}
