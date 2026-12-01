import 'package:andone/main_page/home_tab_view_model.dart';
import 'package:andone/model/todo_model.dart';
import 'package:flutter_test/flutter_test.dart';

// 테스트 기준일: 2024-01-01 은 월요일
// (월=1 … 일=7, DateTime.weekday 기준)
HomeTabViewModel vmAt(DateTime now) => HomeTabViewModel(clock: () => now);

TodoModel todo({
  int difficulty = 3,
  DateTime? start,
  DateTime? end,
  bool isCompleted = false,
  int repeat = 0, // 0 none / 1 daily / 2 weekly
  List<int> repeatDays = const [],
  String? lastCompletedDate,
}) {
  return TodoModel(
    id: 't1',
    title: 'test',
    content: '',
    difficulty: difficulty,
    startTime: start ?? DateTime(2024, 1, 1, 9, 0),
    endTime: end ?? DateTime(2024, 1, 1, 10, 0),
    isCompleted: isCompleted,
    repeat: repeat,
    repeatDays: repeatDays,
    lastCompletedDate: lastCompletedDate,
  );
}

void main() {
  test('기준일 가정 확인: 2024-01-01 은 월요일', () {
    expect(DateTime(2024, 1, 1).weekday, DateTime.monday);
  });

  group('보상 계산 (TC-01, TC-02)', () {
    final vm = HomeTabViewModel();

    test('TC-01 난이도별 골드: 1→10 ~ 5→50', () {
      expect(
        [1, 2, 3, 4, 5].map(vm.goldReward).toList(),
        [10, 15, 20, 30, 50],
      );
    });

    test('난이도별 기분 상승치', () {
      expect(
        [1, 2, 3, 4, 5].map(vm.moodReward).toList(),
        [5, 8, 10, 15, 20],
      );
    });

    test('TC-02 범위 밖 난이도(0, 6, -1)는 기본값(난이도 3과 동일)으로 처리', () {
      for (final d in [0, 6, -1]) {
        expect(vm.goldReward(d), 20, reason: 'difficulty=$d');
        expect(vm.moodReward(d), 10, reason: 'difficulty=$d');
      }
    });
  });

  group('매일 반복 effectiveTime', () {
    test('저장된 시각(시:분)을 오늘 날짜에 얹는다', () {
      final vm = vmAt(DateTime(2024, 3, 15, 22, 30));
      final result = vm.effectiveTime(DateTime(2023, 1, 1, 9, 5));
      expect(result, DateTime(2024, 3, 15, 9, 5));
    });
  });

  group('매주 반복 weeklyEffectiveTimes (TC-06, TC-07)', () {
    test('오늘이 지정 요일이고 종료 전이면 오늘 일정을 반환', () {
      final vm = vmAt(DateTime(2024, 1, 1, 9, 30)); // 월 09:30
      final r = vm.weeklyEffectiveTimes(
        todo(repeat: 2, repeatDays: [1]),
      );
      expect(r.start, DateTime(2024, 1, 1, 9, 0));
      expect(r.end, DateTime(2024, 1, 1, 10, 0));
    });

    test('TC-06 오늘이 지정 요일이어도 종료 시각이 지났으면 다음 주로 이동', () {
      final vm = vmAt(DateTime(2024, 1, 1, 15, 0)); // 월 15:00 (종료 10:00 지남)
      final r = vm.weeklyEffectiveTimes(
        todo(repeat: 2, repeatDays: [1]),
      );
      expect(r.start, DateTime(2024, 1, 8, 9, 0));
    });

    test('TC-07 일요일(7) → 월요일(1) 주 경계 넘기', () {
      final vm = vmAt(DateTime(2024, 1, 7, 20, 0)); // 일 20:00
      final r = vm.weeklyEffectiveTimes(
        todo(repeat: 2, repeatDays: [1, 7]),
      );
      expect(r.start, DateTime(2024, 1, 8, 9, 0)); // 다음 월요일
    });

    test('연말 경계: 2023-12-31(일) → 2024-01-01(월)', () {
      final vm = vmAt(DateTime(2023, 12, 31, 20, 0));
      final r = vm.weeklyEffectiveTimes(
        todo(repeat: 2, repeatDays: [1]),
      );
      expect(r.start, DateTime(2024, 1, 1, 9, 0));
    });

    test('요일 순서가 뒤섞여 저장돼도 가장 가까운 다음 요일 선택', () {
      final vm = vmAt(DateTime(2024, 1, 2, 12, 0)); // 화
      final r = vm.weeklyEffectiveTimes(
        todo(repeat: 2, repeatDays: [5, 3]), // 수(3), 금(5)
      );
      expect(r.start, DateTime(2024, 1, 3, 9, 0)); // 수요일
    });
  });

  group('완료 여부 isCompletedToday', () {
    final vm = vmAt(DateTime(2024, 1, 2, 12, 0));

    test('비반복은 isCompleted 값을 그대로 사용', () {
      expect(vm.isCompletedToday(todo(isCompleted: true)), isTrue);
      expect(vm.isCompletedToday(todo(isCompleted: false)), isFalse);
    });

    test('반복 todo: lastCompletedDate 가 오늘이면 완료', () {
      expect(
        vm.isCompletedToday(todo(repeat: 1, lastCompletedDate: '2024-01-02')),
        isTrue,
      );
    });

    test('반복 todo: lastCompletedDate 가 어제면 미완료(자동 초기화)', () {
      expect(
        vm.isCompletedToday(todo(repeat: 1, lastCompletedDate: '2024-01-01')),
        isFalse,
      );
    });

    test('반복 todo: lastCompletedDate 가 null 이면 미완료', () {
      expect(vm.isCompletedToday(todo(repeat: 1)), isFalse);
    });
  });

  group('표시 여부 shouldShowTodo', () {
    final vm = vmAt(DateTime(2024, 1, 2, 12, 0));

    test('비반복: 오늘/미래 시작이면 표시, 어제 시작이면 숨김(현재 동작)', () {
      expect(vm.shouldShowTodo(todo(start: DateTime(2024, 1, 2, 9))), isTrue);
      expect(vm.shouldShowTodo(todo(start: DateTime(2024, 1, 3, 9))), isTrue);
      expect(vm.shouldShowTodo(todo(start: DateTime(2024, 1, 1, 9))), isFalse);
    });

    test('반복 todo는 항상 표시 (spec: 수정/삭제 접근 보장)', () {
      expect(vm.shouldShowTodo(todo(repeat: 1)), isTrue);
      expect(vm.shouldShowTodo(todo(repeat: 2, repeatDays: [1])), isTrue);
    });
  });

  // ─────────────────────────────────────────────────────────────
  // 결함 재현 / 회귀 테스트
  // ─────────────────────────────────────────────────────────────
  group('회귀 테스트', () {
    // BUG-05 (여러 날에 걸친 todo 미표시)는 재분류되어 테스트에서 제외:
    //  - spec: 비반복 todo는 "해당 날짜에만 표시" → 명세상 정상 동작
    //  - UI(ScheduleSelector)가 시작/종료를 같은 날짜로만 저장해 재현 경로 없음
    //  → 기간 todo 기능이 추가되면 그때 재검토

    test('BUG-001 repeatDays 가 비어있는 매주 todo 도 예외 없이 처리돼야 함', () {
      final vm = vmAt(DateTime(2024, 1, 2, 12, 0));
      expect(
        () => vm.weeklyEffectiveTimes(todo(repeat: 2, repeatDays: [])),
        returnsNormally,
      );
    });
  });
}
