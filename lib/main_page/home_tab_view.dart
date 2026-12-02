import 'dart:async';
import 'dart:math' as math;

import 'package:andone/equipment_page/equipment_page_view_model.dart';
import 'package:andone/main_page/home_tab_view_model.dart';
import 'package:andone/todo_create_page/todo_create_page_view.dart';
import 'package:andone/common/repeat_selector.dart';
import 'package:andone/common/todo_validation.dart';
import 'package:andone/todo_detail_page/todo_detail_page_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeTabView extends ConsumerStatefulWidget {
  const HomeTabView({super.key});

  @override
  ConsumerState<HomeTabView> createState() => _HomeTabViewState();
}

class _HomeTabViewState extends ConsumerState<HomeTabView>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _xAnim;
  late Animation<double> _yAnim;
  Timer? _timeRefreshTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(homeTabViewModelProvider).checkDailyMoodDecrease();
    });
    _timeRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 10000),
    )..repeat(reverse: true);

    _xAnim = Tween<double>(begin: -1.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );

    _yAnim = Tween<double>(begin: 0, end: 1).animate(_animController);
  }

  @override
  void dispose() {
    _animController.dispose();
    _timeRefreshTimer?.cancel();
    super.dispose();
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return "$hour:$minute";
  }

  String _getRemainingTime(DateTime startTime, DateTime endTime) {
    final now = DateTime.now();
    if (now.isAfter(endTime)) return "종료됨";
    final diff = startTime.difference(now);
    if (diff.isNegative) return "시작됨";
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    final minutes = diff.inMinutes % 60;
    if (days > 0) return "$days일 $hours시간 전";
    if (hours > 0) return "$hours시간 $minutes분 전";
    return "$minutes분 전";
  }

  String _getRepeatLabel(int repeat, List<int> repeatDays) {
    const dayLabels = ['월', '화', '수', '목', '금', '토', '일'];
    if (repeat == RepeatType.daily.index) return '매일';
    if (repeat == RepeatType.weekly.index && repeatDays.isNotEmpty) {
      final days = repeatDays.map((d) => dayLabels[d - 1]).join('·');
      return '매주 $days';
    }
    return '';
  }

  String _getMoodEmoji(double moodRatio) {
    if (moodRatio >= 0.8) return '😊';
    if (moodRatio >= 0.5) return '😐';
    if (moodRatio >= 0.2) return '😢';
    return '😫';
  }

  @override
  Widget build(BuildContext context) {
    final todoAsync = ref.watch(todoListProvider);
    final userAsync = ref.watch(userProvider);
    final viewModel = ref.read(homeTabViewModelProvider);
    final user = userAsync.value;

    final itemAsync = ref.watch(itemListProvider);
    final equippedItems = user?.equippedItems ?? {};
    final equippedAccessoryId = equippedItems['accessory'];
    final equippedAccessory = itemAsync.asData?.value
        .where((i) => i.id == equippedAccessoryId)
        .firstOrNull;

    final mood = user?.mood ?? 50;
    final maxMood = user?.maxMood ?? 100;
    final moodRatio = mood / maxMood;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A),
      body: SafeArea(
        child: Column(
          children: [
            // 상단 캐릭터 영역
            Expanded(
              flex: 4,
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2D2D2D),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white10, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    children: [
                      // 닉네임 + 골드
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            user?.nickname ?? 'My Pet',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Row(
                            children: [
                              const Text('🪙', style: TextStyle(fontSize: 14)),
                              const SizedBox(width: 4),
                              Text(
                                '${user?.gold ?? 0}',
                                style: const TextStyle(
                                  color: Colors.amber,
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // 문어 캐릭터
                      Expanded(
                        child: AnimatedBuilder(
                          animation: _animController,
                          builder: (context, child) {
                            final dy =
                                math.sin(_animController.value * math.pi) * 8;
                            final isRight =
                                _animController.status ==
                                AnimationStatus.forward;
                            final characterAsset = mood <= 20
                                ? (isRight
                                      ? 'assets/image/character/my_pet_cry_right.png'
                                      : 'assets/image/character/my_pet_cry_left.png')
                                : (isRight
                                      ? 'assets/image/character/my_pet_right.png'
                                      : 'assets/image/character/my_pet_left.png');

                            return Align(
                              alignment: Alignment(
                                _xAnim.value,
                                0.6 + dy * 0.05,
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Image.asset(
                                    characterAsset,
                                    width: 72,
                                    height: 96,
                                    fit: BoxFit.contain,
                                    filterQuality: FilterQuality.none,
                                  ),
                                  if (equippedAccessory != null &&
                                      equippedAccessory.assetPath.isNotEmpty)
                                    Image.asset(
                                      equippedAccessory.assetPath,
                                      width: 72,
                                      height: 96,
                                      fit: BoxFit.contain,
                                      filterQuality: FilterQuality.none,
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      // 기분 바
                      Row(
                        children: [
                          Text(
                            _getMoodEmoji(moodRatio),
                            style: const TextStyle(fontSize: 16),
                          ),
                          const SizedBox(width: 6),
                          const Text(
                            '기분',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: moodRatio,
                                minHeight: 8,
                                backgroundColor: Colors.grey[700],
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  moodRatio >= 0.5
                                      ? Colors.pinkAccent
                                      : Colors.blueGrey,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$mood/$maxMood',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 하단 Todo 리스트 영역
            Expanded(
              flex: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    // 제목 + 추가 버튼 (FAB가 마지막 카드를 가리던 BUG-004 해결)
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            "오늘의 퀘스트 (To-do)",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _PixelButton(
                          icon: Icons.add,
                          label: '추가',
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    const TodoCreatePageView(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: todoAsync.when(
                        data: (todos) {
                          final filtered =
                              todos.where(viewModel.shouldShowTodo).toList()
                                ..sort(
                                  (a, b) => viewModel
                                      .resolveStart(a)
                                      .compareTo(viewModel.resolveStart(b)),
                                );
                          if (filtered.isEmpty) {
                            return const Center(child: Text("오늘의 퀘스트가 없습니다!"));
                          }
                          return ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final todo = filtered[index];
                              final completed = viewModel.isCompletedToday(
                                todo,
                              );
                              return Card(
                                elevation: 0,
                                color: Colors.grey[100],
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            TodoDetailPageView(todo: todo),
                                      ),
                                    );
                                  },
                                  title: Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          todo.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            decoration: completed
                                                ? TextDecoration.lineThrough
                                                : TextDecoration.none,
                                            color: completed
                                                ? Colors.grey
                                                : Colors.black,
                                          ),
                                        ),
                                      ),
                                      if (todo.repeat != 0) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.blue.withOpacity(
                                              0.15,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            _getRepeatLabel(
                                              todo.repeat,
                                              todo.repeatDays,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: Colors.blue,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  subtitle: Text(
                                    "${_formatTime(todo.startTime)} ~ ${_formatTime(todo.endTime)}",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.access_time,
                                        size: 14,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        () {
                                          if (todo.repeat ==
                                              RepeatType.weekly.index) {
                                            final times = viewModel
                                                .weeklyEffectiveTimes(todo);
                                            return _getRemainingTime(
                                              times.start,
                                              times.end,
                                            );
                                          }
                                          return _getRemainingTime(
                                            todo.repeat ==
                                                    RepeatType.daily.index
                                                ? viewModel.effectiveTime(
                                                    todo.startTime,
                                                  )
                                                : todo.startTime,
                                            todo.repeat ==
                                                    RepeatType.daily.index
                                                ? viewModel.effectiveTime(
                                                    todo.endTime,
                                                  )
                                                : todo.endTime,
                                          );
                                        }(),
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: Icon(
                                          completed
                                              ? Icons.check_circle
                                              : Icons.radio_button_unchecked,
                                          color: completed
                                              ? Colors.green
                                              : Colors.grey,
                                        ),
                                        onPressed: completed
                                            ? null
                                            : () async {
                                                if (!isActiveToday(
                                                  todo.repeat,
                                                  todo.repeatDays,
                                                )) {
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        '오늘은 이 퀘스트의 활성 요일이 아니에요',
                                                      ),
                                                    ),
                                                  );
                                                  return;
                                                }
                                                final confirm = await showDialog<bool>(
                                                  context: context,
                                                  builder: (context) => AlertDialog(
                                                    title: const Text('퀘스트 완료'),
                                                    content: const Text(
                                                      '완료하면 다시 취소할 수 없어요.\n정말 완료할까요?',
                                                    ),
                                                    actions: [
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              context,
                                                              false,
                                                            ),
                                                        child: const Text('취소'),
                                                      ),
                                                      TextButton(
                                                        onPressed: () =>
                                                            Navigator.pop(
                                                              context,
                                                              true,
                                                            ),
                                                        child: const Text(
                                                          '완료',
                                                          style: TextStyle(
                                                            color: Colors.green,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                                if (confirm == true) {
                                                  await viewModel.toggleTodo(
                                                    todo.id,
                                                    completed,
                                                    difficulty: todo.difficulty,
                                                    repeat: todo.repeat,
                                                  );
                                                }
                                              },
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (err, stack) =>
                            Center(child: Text("에러 발생: $err")),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 납작한 파란 버튼 (테두리·그림자·입체감 없음).
/// 누르는 동안에는 배경이 살짝 어두워진다.
class _PixelButton extends StatefulWidget {
  const _PixelButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  State<_PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends State<_PixelButton> {
  static const _fill = Color(0xFF2196F3);
  static const _fillPressed = Color(0xFF1976D2);

  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _pressed ? _fillPressed : _fill,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 18, color: Colors.white),
              const SizedBox(width: 4),
              Text(
                widget.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
