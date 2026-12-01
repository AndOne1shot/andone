// todo 입력값 검증용 순수 함수 모음 (화면/Firebase 의존 없음 → unit 테스트 가능)

/// [date]가 오늘보다 이전 날짜인지 판단한다. 시간은 무시하고 날짜만 비교한다.
/// [now]를 주입하면 테스트에서 현재 시각을 고정할 수 있다.
bool isBeforeToday(DateTime date, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final target = DateTime(date.year, date.month, date.day);
  return target.isBefore(today);
}
