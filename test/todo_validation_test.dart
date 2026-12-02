import 'package:andone/common/todo_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isActiveToday (BUG-002 / TC-13)', () {
    final tue = DateTime(2024, 1, 2, 12, 0); // 화 (weekday 2)
    const none = 0, daily = 1, weekly = 2;

    test('매주 반복: 지정하지 않은 요일(월·수·금 중 화)은 완료 불가', () {
      expect(isActiveToday(weekly, [1, 3, 5], now: tue), isFalse);
    });

    test('매주 반복: 지정한 요일이면 완료 가능', () {
      expect(isActiveToday(weekly, [2, 4], now: tue), isTrue);
    });

    test('경계: 일요일(7) 지정 후 일요일에 완료 가능', () {
      expect(isActiveToday(weekly, [7], now: DateTime(2024, 1, 7, 9)), isTrue);
    });

    test('매일 반복·반복 없음은 항상 완료 가능', () {
      expect(isActiveToday(daily, [], now: tue), isTrue);
      expect(isActiveToday(none, [], now: tue), isTrue);
    });

    test('방어: 매주인데 요일이 비어 있는 데이터는 막지 않음 (BUG-001 기준)', () {
      expect(isActiveToday(weekly, [], now: tue), isTrue);
    });
  });

  group('isBeforeToday (IMP-001 / TC-18)', () {
    final now = DateTime(2024, 1, 2, 12, 0); // 화 12:00

    test('어제 날짜는 과거로 판단', () {
      expect(isBeforeToday(DateTime(2024, 1, 1, 23, 59), now: now), isTrue);
    });

    test('경계: 오늘 00:00 은 과거가 아님', () {
      expect(isBeforeToday(DateTime(2024, 1, 2, 0, 0), now: now), isFalse);
    });

    test('경계: 오늘이면 이미 지난 시각이어도 과거가 아님 (날짜만 비교)', () {
      expect(isBeforeToday(DateTime(2024, 1, 2, 6, 0), now: now), isFalse);
    });

    test('내일은 과거가 아님', () {
      expect(isBeforeToday(DateTime(2024, 1, 3, 9, 0), now: now), isFalse);
    });

    test('월/연 경계: 1월 1일 기준 12월 31일은 과거', () {
      expect(
        isBeforeToday(DateTime(2023, 12, 31, 23, 0), now: DateTime(2024, 1, 1, 0, 5)),
        isTrue,
      );
    });
  });
}
