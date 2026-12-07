import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'history_screen.dart';
import 'main.dart';
import 'palette.dart';
import 'store.dart';

/// 3×3 판에서 둘레 8칸을 시계 방향으로 도는 순서(행 우선 칸 번호). 4번이 가운데.
const ring = [0, 1, 2, 5, 8, 7, 6, 3];

/// 불이 [from] 칸에 있을 때 [laps]바퀴를 더 돌고 [target] 칸에서 멈추려면 몇 칸을 지나야 하는지.
int stepsTo(int from, int target, int n, {int laps = 3}) => n * laps + (target - from) % n;

class FolderScreen extends StatefulWidget {
  const FolderScreen({super.key, required this.folderId, this.startEditing = false});
  final String folderId;
  final bool startEditing;

  @override
  State<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends State<FolderScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))
        ..addListener(_onTick)
        ..addStatusListener(_onStatus);
  late final Animation<double> _curve = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
  final _rng = Random();

  late bool _editing = widget.startEditing;
  int _lit = -1; // 불이 켜진 후보 번호, 없으면 -1
  bool _done = false;
  int _from = 0, _steps = 0, _target = 0;
  double _turn = 0; // 판 위에 손가락으로 그린 각도 합
  double? _lastAngle;

  Folder? get _folder => store.byId(widget.folderId);
  bool get _spinning => _ctrl.isAnimating;

  @override
  void initState() {
    super.initState();
    if (widget.startEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _addItems());
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTick() {
    final n = _folder?.items.length ?? 0;
    if (n == 0) return;
    final lit = (_from + (_curve.value * _steps).floor()) % n;
    if (lit != _lit) {
      HapticFeedback.selectionClick();
      setState(() => _lit = lit);
    }
  }

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed) _finish();
  }

  void _finish() {
    final f = _folder;
    if (f == null) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _lit = _target;
      _done = true;
    });
    store.addPick(f, f.items[_target]);
  }

  void _spin() {
    final f = _folder;
    if (f == null || _spinning || _editing) return;
    final n = f.items.length;
    if (n < 2) {
      _addItems();
      return;
    }
    _target = _rng.nextInt(n);
    _from = _lit < 0 ? 0 : _lit;
    _steps = stepsTo(_from, _target, n);
    setState(() => _done = false);
    if (MediaQuery.of(context).disableAnimations) {
      _finish();
    } else {
      _ctrl.forward(from: 0);
    }
  }

  void _reset() {
    _ctrl.stop();
    _lit = -1;
    _done = false;
  }

  void _toggleEdit() => setState(() {
        _reset();
        _editing = !_editing;
      });

  /// 「+」를 누르면 시트가 열리고, 하나 넣을 때마다 다시 열린다. 내리면 멈춘다.
  Future<void> _addItems() async {
    final f = _folder;
    if (f == null) return;
    setState(() {
      _reset();
      _editing = true;
    });
    while (f.items.length < maxItems && mounted) {
      final name = await askName(context,
          title: '후보 넣기 (${f.items.length + 1}/$maxItems)', action: '넣기', hint: '예: 김치찌개');
      if (name == null || !mounted) return;
      if (f.items.contains(name)) {
        _toast('「$name」은(는) 이미 있어요');
        continue;
      }
      store.addItem(f, name);
    }
  }

  Future<void> _renameItem(Folder f, int i) async {
    final name = await askName(context, title: '후보 이름 고치기', action: '고치기', initial: f.items[i]);
    if (name == null || name == f.items[i]) return;
    if (f.items.contains(name)) {
      _toast('「$name」은(는) 이미 있어요');
      return;
    }
    store.renameItem(f, i, name);
  }

  Future<void> _renameFolder(Folder f) async {
    final name = await askName(context, title: '폴더 이름 바꾸기', action: '바꾸기', initial: f.name);
    if (name != null) store.renameFolder(f, name);
  }

  Future<void> _deleteFolder(Folder f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('「${f.name}」 폴더를 지울까요?'),
        content: const Text('후보와 돌린 기록도 함께 지워지고, 되돌릴 수 없어요.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('지우기')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    Navigator.pop(context);
    store.deleteFolder(f);
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // 판 위에 손가락으로 원을 그리면 돌린다.
  void _panStart(DragStartDetails d, double side) {
    _turn = 0;
    _lastAngle = _angle(d.localPosition, side);
  }

  void _panUpdate(DragUpdateDetails d, double side) {
    final a = _angle(d.localPosition, side);
    final last = _lastAngle;
    _lastAngle = a;
    if (last == null) return;
    var delta = a - last;
    if (delta > pi) delta -= 2 * pi;
    if (delta < -pi) delta += 2 * pi;
    _turn += delta;
    if (_turn.abs() > 4.2) {
      _turn = 0;
      _lastAngle = null;
      _spin();
    }
  }

  double _angle(Offset o, double side) => atan2(o.dy - side / 2, o.dx - side / 2);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final f = _folder;
        if (f == null) return const Scaffold();
        final p = Palette.of(context);
        final n = f.items.length;
        if (_lit >= n) _reset(); // 후보가 지워져 불이 칸 밖에 있을 때

        final String hint;
        if (_editing) {
          hint = '칸을 누르면 이름을 고쳐요. 후보는 8개까지 넣을 수 있어요.';
        } else if (n < 2) {
          hint = '후보가 2개 이상이어야 돌릴 수 있어요.';
        } else if (_done) {
          hint = '';
        } else {
          hint = '가운데를 누르거나 판에 원을 그리면 돌아가요.';
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(f.name, overflow: TextOverflow.ellipsis),
            actions: [
              TextButton(
                onPressed: _spinning
                    ? null
                    : () => Navigator.push(
                        context, MaterialPageRoute(builder: (_) => HistoryScreen(folder: f))),
                child: const Text('기록'),
              ),
              TextButton(onPressed: _spinning ? null : _toggleEdit, child: Text(_editing ? '완료' : '편집')),
              PopupMenuButton<int>(
                tooltip: '폴더 메뉴',
                enabled: !_spinning,
                onSelected: (v) => v == 0 ? _renameFolder(f) : _deleteFolder(f),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 0, child: Text('폴더 이름 바꾸기')),
                  PopupMenuItem(value: 1, child: Text('폴더 지우기')),
                ],
              ),
            ],
          ),
          bottomNavigationBar: _done && !_editing
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: FilledButton(onPressed: _spin, child: const Text('다시 돌리기')),
                  ),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
                child: Text(
                  n < 2 ? '후보 $n개' : '후보 $n개 · 모두 같은 확률',
                  style: TextStyle(fontSize: 14, color: p.muted),
                ),
              ),
              LayoutBuilder(builder: (context, c) {
                final side = c.maxWidth;
                return GestureDetector(
                  onPanStart: _editing ? null : (d) => _panStart(d, side),
                  onPanUpdate: _editing ? null : (d) => _panUpdate(d, side),
                  child: SizedBox.square(dimension: side, child: _board(f, p)),
                );
              }),
              const SizedBox(height: 24),
              Text(hint,
                  textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.6, color: p.muted)),
            ],
          ),
        );
      },
    );
  }

  Widget _board(Folder f, Palette p) {
    const gap = 10.0;
    final firstEmpty = f.items.length;
    Widget cell(int c) {
      if (c == 4) return _center(f, p);
      final i = ring.indexOf(c);
      if (i < f.items.length) return _tile(f, p, i);
      return _emptySlot(p, showAdd: i == firstEmpty);
    }

    return Column(children: [
      for (var r = 0; r < 3; r++) ...[
        if (r > 0) const SizedBox(height: gap),
        Expanded(
          child: Row(children: [
            for (var col = 0; col < 3; col++) ...[
              if (col > 0) const SizedBox(width: gap),
              Expanded(child: cell(r * 3 + col)),
            ],
          ]),
        ),
      ],
    ]);
  }

  Widget _tile(Folder f, Palette p, int i) {
    final on = i == _lit;
    final bg = on ? p.accent : p.tile(i);
    final fg = on ? p.onAccent : p.ink;
    return AnimatedScale(
      scale: on && _done ? 1.07 : 1,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        elevation: on ? 6 : 0,
        shadowColor: p.accent.withValues(alpha: 0.5),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: _editing ? () => _renameItem(f, i) : null,
          child: Stack(children: [
            Center(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  f.items[i],
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.25, color: fg),
                ),
              ),
            ),
            if (_editing)
              Positioned(
                top: 0,
                right: 0,
                child: IconButton(
                  tooltip: '「${f.items[i]}」 지우기',
                  iconSize: 18,
                  color: p.muted,
                  onPressed: () => setState(() {
                    _reset();
                    store.removeItem(f, i);
                  }),
                  icon: const Icon(Icons.close),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _emptySlot(Palette p, {required bool showAdd}) {
    return Material(
      color: p.empty,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: showAdd
          ? InkWell(
              onTap: _spinning ? null : _addItems,
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add, color: p.accent, size: 26),
                  if (_editing)
                    Text('추가', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.accent)),
                ]),
              ),
            )
          : const SizedBox.expand(),
    );
  }

  Widget _center(Folder f, Palette p) {
    final n = f.items.length;
    final Widget child;
    final String label;
    if (_editing) {
      label = '편집 끝내기';
      child = Text('완료', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: p.accent));
    } else if (n < 2) {
      label = '후보 넣기';
      child = Text('후보를\n2개 이상\n넣어 주세요',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, height: 1.35, fontWeight: FontWeight.w700, color: p.accent));
    } else if (_done && _lit >= 0) {
      label = '뽑힌 후보 ${f.items[_lit]}';
      child = Column(mainAxisSize: MainAxisSize.min, children: [
        Text('뽑혔어요', style: TextStyle(fontSize: 12, color: p.muted)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(f.items[_lit],
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.4, color: p.ink)),
        ),
      ]);
    } else {
      label = '돌리기';
      child = Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.autorenew_rounded, color: p.accent, size: 30),
        Text(_spinning ? '도는 중' : '돌리기',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.accent)),
      ]);
    }
    final VoidCallback? onTap = _editing ? _toggleEdit : (n < 2 ? _addItems : (_spinning ? null : _spin));
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: p.surface,
          shape: const CircleBorder(),
          elevation: 3,
          shadowColor: p.ink.withValues(alpha: 0.25),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Center(child: Padding(padding: const EdgeInsets.all(8), child: child)),
          ),
        ),
      ),
    );
  }
}
