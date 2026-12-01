import 'package:andone/common/todo_validation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
