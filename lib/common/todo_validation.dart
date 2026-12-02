// todo 입력값 검증용 순수 함수 모음 (화면/Firebase 의존 없음 → unit 테스트 가능)

/// 오늘 이 todo를 완료할 수 있는 요일인지 판단한다. (BUG-002 / TC-13)
/// 매주 반복(repeat == 2)은 지정한 요일에만 완료할 수 있다.
/// 매일·반복 없음은 항상 가능하고, 요일이 비어 있는 잘못된 데이터는
/// 판단할 수 없어 막지 않는다. (BUG-001 방어 기준과 동일)
bool isActiveToday(int repeat, List<int> repeatDays, {DateTime? now}) {
  const weekly = 2; // RepeatType.weekly.index (화면 의존을 피하려고 상수로 둠)
  if (repeat != weekly || repeatDays.isEmpty) return true;
  final n = now ?? DateTime.now();
  return repeatDays.contains(n.weekday);
}

/// [date]가 오늘보다 이전 날짜인지 판단한다. 시간은 무시하고 날짜만 비교한다.
/// [now]를 주입하면 테스트에서 현재 시각을 고정할 수 있다.
bool isBeforeToday(DateTime date, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final target = DateTime(date.year, date.month, date.day);
  return target.isBefore(today);
}
