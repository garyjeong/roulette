import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'history_screen.dart';
import 'main.dart';
import 'palette.dart';
import 'store.dart';
import 'wheel.dart';

/// 핀이 딸깍판을 칠 때 나는 소리. 안드로이드 SoundPool을 MainActivity가 튼다(없으면 조용히 넘어간다).
const _clickSound = OptionalMethodChannel('roulette/click');

/// 핀에 밀렸던 딸깍판이 제자리로 튕겨 돌아오는 용수철(약 14Hz, 60ms 안에 잦아듦).
final _spring = SpringSimulation(const SpringDescription(mass: 1, stiffness: 8100, damping: 34), 1, 0, 0);

const _ease = Cubic(0.2, 0.8, 0.2, 1);

enum _Phase { idle, spinning, landed, result }

class FolderScreen extends StatefulWidget {
  const FolderScreen({super.key, required this.folderId, this.startEditing = false});
  final String folderId;
  final bool startEditing;

  @override
  State<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends State<FolderScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final _rng = Random();
  final _angle = ValueNotifier<double>(0); // 판 각도(°), 위쪽 0°·시계 방향 +
  final _flap = ValueNotifier<double>(0); // 딸깍판 기울기(°)
  final _textFade = ValueNotifier<double>(1); // 빨리 돌 때 이름을 흐리게

  _Phase _phase = _Phase.idle;
  SpinPlan? _plan;
  double _planAt = -1; // 첫 프레임에서 정한다
  bool _saved = false;
  int _win = -1; // 마지막으로 뽑힌 칸
  String _winName = '';
  Timer? _reveal;

  // 손으로 돌리기
  int? _pointer;
  Offset _downAt = Offset.zero;
  bool _dragging = false;
  double _grab = 0; // 손가락이 가리키는 각도
  final _samples = <(double, double)>[]; // 마지막 0.1초의 (시각, 판 각도)
  double? _flickAt; // 약하게 튕겨 잠깐 미끄러지는 중
  double _flickFrom = 0, _flickV = 0;

  // 딸깍판·소리·진동
  int _dir = 1;
  int _lastPin = 0;
  double _prevAngle = 0, _prevAt = 0;
  double _held = 0; // 핀에 밀려 있는 기울기
  double? _springAt;
  double _springFrom = 0;
  double _lastClick = -1, _lastBuzz = -1;

  late int _shownN = _n;

  /// 지금 그리는 프레임의 시각(초). 움직임은 모두 이 시계로 계산한다(테스트의 가짜 시계와도 맞는다).
  double get _now => SchedulerBinding.instance.currentFrameTimeStamp.inMicroseconds / 1e6;
  Folder? get _folder => store.byId(widget.folderId);
  int get _n => _folder?.items.length ?? 0;
  bool get _busy => _phase == _Phase.spinning || _phase == _Phase.landed;

  @override
  void initState() {
    super.initState();
    if (_n >= 2) _angle.value = -pinGap(_n) / 2; // 딸깍판이 핀 사이에서 시작
    if (widget.startEditing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _addItems());
    }
  }

  @override
  void dispose() {
    // 돌던 중에 나가도 이미 뽑힌 결과는 기록에 남긴다.
    final plan = _plan, f = _folder;
    if (plan != null && !_saved && f != null && plan.winner < f.items.length) {
      final name = f.items[plan.winner];
      scheduleMicrotask(() => store.addPick(f, name));
    }
    _reveal?.cancel();
    _ticker.dispose();
    _angle.dispose();
    _flap.dispose();
    _textFade.dispose();
    super.dispose();
  }

  // ── 움직임 ──────────────────────────────────────────

  void _wake() {
    if (_n >= 2) _lastPin = (_angle.value / pinGap(_n)).floor();
    _prevAngle = _angle.value;
    _prevAt = -1;
    if (!_ticker.isActive) _ticker.start();
  }

  void _tick(Duration _) {
    final now = _now;
    if (_prevAt < 0) _prevAt = now;
    final plan = _plan;
    if (plan != null && _planAt < 0) _planAt = now;
    if (_flickAt != null && _flickAt! < 0) _flickAt = now;
    var a = _angle.value;
    final double speed;
    if (plan != null) {
      final t = now - _planAt;
      a = plan.angleAt(t);
      speed = plan.speedAt(t);
      _dir = plan.dir;
    } else if (_flickAt != null) {
      final t = min(now - _flickAt!, 0.18);
      a = _flickFrom + _flickV * (t - t * t / 0.36);
      speed = (_flickV * (1 - t / 0.18)).abs();
      if (t >= 0.18) _flickAt = null;
    } else {
      speed = (a - _prevAngle).abs() / max(now - _prevAt, 1 / 240);
    }
    if (plan == null && a != _prevAngle) _dir = a > _prevAngle ? 1 : -1;
    _prevAngle = a;
    _prevAt = now;
    _angle.value = a;
    _textFade.value = 1 - 0.65 * ((speed - 480) / 240).clamp(0.0, 1.0);
    if (_n >= 2) {
      final q = pinGap(_n);
      _pinPass(a, q, speed, now, plan != null && now - _planAt > plan.end - 0.25);
      _flap.value = _flapper(a, q, now);
    }
    if (plan != null && now - _planAt >= plan.end) _land(plan);
    if (_plan == null && _flickAt == null && _pointer == null && _springAt == null) _ticker.stop();
  }

  /// 핀이 딸깍판을 넘어갈 때 한 번 딸깍. 소리는 초당 12번, 진동은 0.25초에 한 번까지.
  void _pinPass(double a, double q, double speed, double now, bool ending) {
    final k = (a / q).floor();
    if (k == _lastPin) return;
    _lastPin = k;
    if (store.soundOn && now - _lastClick >= 1 / 12) {
      _lastClick = now;
      _clickSound.invokeMethod<void>('play', speed >= 600 ? 0.18 : (speed >= 180 ? 0.30 : 0.45));
    }
    if (speed < 600 && !ending && now - _lastBuzz >= 0.25) {
      _lastBuzz = now;
      speed >= 180 ? HapticFeedback.selectionClick() : HapticFeedback.lightImpact();
    }
  }

  /// 다가오는 핀이 5.5° 앞에서 딸깍판을 밀기 시작해 최대 26°까지 휜다. 핀이 지나가면 용수철로 돌아온다.
  double _flapper(double a, double q, double now) {
    final d = (-_dir * a) % q;
    if (d < 5.5) {
      final x = 1 - d / 5.5;
      _held = -_dir * 26 * x * x * (3 - 2 * x);
      _springAt = null;
      return _held;
    }
    if (_held != 0) {
      _springFrom = _held;
      _springAt = now;
      _held = 0;
    }
    final at = _springAt;
    if (at == null) return 0;
    final t = now - at;
    final v = _springFrom * _spring.x(t);
    if (t > 0.5 || (v.abs() < 0.15 && (_springFrom * _spring.dx(t)).abs() < 2)) {
      _springAt = null;
      return 0;
    }
    return v.sign == _springFrom.sign ? v : v.clamp(-9.0, 9.0);
  }

  void _spin({int dir = 1, double speed = 0}) {
    if (_n < 2 || _busy) return;
    _flickAt = null;
    _plan = SpinPlan.make(_rng, _n, _angle.value, dir: dir, speed: speed);
    _planAt = -1;
    _saved = false;
    setState(() {
      _reveal?.cancel();
      _phase = _Phase.spinning;
    });
    _wake();
  }

  void _land(SpinPlan plan) {
    _plan = null;
    HapticFeedback.mediumImpact();
    final f = _folder;
    final name = f != null && plan.winner < f.items.length ? f.items[plan.winner] : '';
    if (!_saved && f != null && name.isNotEmpty) {
      _saved = true;
      store.addPick(f, name);
    }
    setState(() {
      _phase = _Phase.landed;
      _win = plan.slot;
      _winName = name;
    });
    _reveal = Timer(const Duration(milliseconds: 400), () {
      if (mounted) setState(() => _phase = _Phase.result);
    });
  }

  void _clearResult() {
    _reveal?.cancel();
    if (_phase == _Phase.result) _phase = _Phase.idle;
  }

  // ── 손으로 돌리기 ──────────────────────────────────────

  bool _canGrab(Offset pos) {
    final r = (pos - wheelCenter).distance;
    return _n >= 2 && !_busy && r >= 48 && r <= 176;
  }

  double _pointerAngle(Offset pos) => atan2(pos.dx - wheelCenter.dx, wheelCenter.dy - pos.dy) * 180 / pi;

  void _down(PointerDownEvent e) {
    if (_pointer != null || !_canGrab(e.localPosition)) return;
    _pointer = e.pointer;
    _downAt = e.localPosition;
    _dragging = false;
    _flickAt = null;
    _wake();
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    final pos = e.localPosition;
    if (!_dragging) {
      if ((pos - _downAt).distance < 8) return;
      _dragging = true;
      _grab = _pointerAngle(pos);
      _samples.clear();
      if (_phase == _Phase.result) setState(_clearResult);
      return;
    }
    if ((pos - wheelCenter).distance < 40) return; // 가운데 가까이선 마지막 각도를 지킨다
    final g = _pointerAngle(pos);
    var d = g - _grab;
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    _grab = g;
    _angle.value += d;
    final t = e.timeStamp.inMicroseconds / 1e6;
    _samples.add((t, _angle.value));
    while (_samples.length > 2 && t - _samples.first.$1 > 0.1) {
      _samples.removeAt(0);
    }
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    _pointer = null;
    if (!_dragging) return;
    _dragging = false;
    final v = _releaseSpeed(e.timeStamp.inMicroseconds / 1e6);
    if (e is PointerUpEvent && v.abs() >= 200) {
      _spin(dir: v > 0 ? 1 : -1, speed: v.abs());
    } else if (v != 0) {
      // 약하게 놓으면 0.18초 동안 조금(최대 18°) 미끄러지고 멈춘다. 뽑기는 없다.
      _flickAt = -1;
      _flickFrom = _angle.value;
      _flickV = v.clamp(-200.0, 200.0);
    }
  }

  /// 놓기 직전 0.1초의 각도를 직선으로 맞춘 기울기(°/s). 0.12초 넘게 멈춰 있었으면 0.
  double _releaseSpeed(double upAt) {
    if (_samples.length < 2 || upAt - _samples.last.$1 > 0.12) return 0;
    final n = _samples.length;
    var mt = 0.0, ma = 0.0;
    for (final (t, a) in _samples) {
      mt += t / n;
      ma += a / n;
    }
    var num = 0.0, den = 0.0;
    for (final (t, a) in _samples) {
      num += (t - mt) * (a - ma);
      den += (t - mt) * (t - mt);
    }
    return den == 0 ? 0 : num / den;
  }

  // ── 후보·폴더 고치기 ──────────────────────────────────

  /// 「후보 넣기」를 누르면 이름 시트가 열리고, 하나 넣을 때마다 다시 열린다. 내리면 멈춘다.
  Future<void> _addItems() async {
    final f = _folder;
    if (f == null || _busy) return;
    setState(_clearResult);
    while (f.items.length < maxItems && mounted) {
      final name = await askName(context,
          title: '후보 넣기 (${f.items.length + 1}/$maxItems)',
          action: '넣기',
          hint: '예: 김치찌개',
          taken: f.items.contains);
      if (name == null || !mounted) return;
      store.addItem(f, name);
    }
  }

  Future<void> _renameItem(Folder f, int i) async {
    final name = await askName(context,
        title: '후보 이름 고치기', action: '고치기', initial: f.items[i], taken: f.items.contains);
    if (name != null && name != f.items[i]) store.renameItem(f, i, name);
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

  Future<void> _openEditor() async {
    final f = _folder;
    if (f == null || _busy) return;
    setState(_clearResult);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.9),
      builder: (sheet) => ListenableBuilder(
        listenable: store,
        builder: (sheet, _) {
          final p = Palette.of(sheet);
          final n = f.items.length;
          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 8, 12),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('후보 편집 · $n/$maxItems',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                ),
                for (var i = 0; i < n; i++)
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Row(children: [
                      _Dot(color: p.slots[i]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(f.items[i], style: TextStyle(fontSize: 17, height: 1.35, color: p.ink)),
                      ),
                      IconButton(
                        tooltip: '「${f.items[i]}」 이름 고치기',
                        onPressed: () => _renameItem(f, i),
                        icon: Icon(Icons.edit_outlined, color: p.muted),
                      ),
                      IconButton(
                        tooltip: '「${f.items[i]}」 지우기',
                        onPressed: () => store.removeItem(f, i),
                        icon: Icon(Icons.close_rounded, color: p.muted),
                      ),
                    ]),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(0, 12, 12, 8),
                  child: FilledButton.icon(
                    onPressed: n < maxItems ? _addItems : null,
                    icon: const Icon(Icons.add),
                    label: Text(n < maxItems ? '후보 넣기' : '후보는 $maxItems개까지예요'),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.drive_file_rename_outline, color: p.muted),
                  title: const Text('폴더 이름 바꾸기'),
                  onTap: () => _renameFolder(f),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.delete_outline_rounded, color: p.muted),
                  title: const Text('폴더 지우기'),
                  onTap: () {
                    Navigator.pop(sheet);
                    _deleteFolder(f);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  /// 후보 수가 바뀌면 핀 간격도 바뀐다. 딸깍판이 핀 사이에 오게 판을 맞춘다.
  void _align() {
    if (!mounted || _n < 2 || _busy) return;
    final q = pinGap(_n);
    _angle.value = ((_angle.value / q).floor() + 0.5) * q;
    _flap.value = 0;
  }

  // ── 화면 ──────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final f = _folder;
        if (f == null) return const Scaffold();
        final p = Palette.of(context);
        final n = f.items.length;
        if (n != _shownN) {
          _shownN = n;
          WidgetsBinding.instance.addPostFrameCallback((_) => _align());
        }
        final side = min(336.0, MediaQuery.sizeOf(context).width - 48);
        final slots = slotCount(n);
        final info = switch (n) {
          0 => '후보를 2개 이상 넣어 주세요',
          1 => '1개 더 넣으면 돌릴 수 있어요',
          _ => '후보 $n개 · ${slots > n ? '${slots ~/ n}칸씩 · ' : ''}모두 같은 확률',
        };
        final shown = _phase == _Phase.result;

        return Scaffold(
          appBar: AppBar(
            title: Text(f.name, overflow: TextOverflow.ellipsis),
            actions: [
              IconButton(
                tooltip: store.soundOn ? '소리 끄기' : '소리 켜기',
                onPressed: () => store.soundOn = !store.soundOn,
                icon: Icon(store.soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded),
              ),
              IconButton(
                tooltip: '기록',
                onPressed: _busy
                    ? null
                    : () => Navigator.push(context, MaterialPageRoute(builder: (_) => HistoryScreen(folder: f))),
                icon: const Icon(Icons.history_rounded),
              ),
              IconButton(
                tooltip: '후보 편집',
                onPressed: _busy ? null : _openEditor,
                icon: const Icon(Icons.edit_outlined),
              ),
              const SizedBox(width: 4),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(padding: const EdgeInsets.fromLTRB(24, 8, 24, 16), child: _button(p, n)),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            children: [
              SizedBox(
                height: 24,
                child: Center(child: Text(info, style: TextStyle(fontSize: 14, color: p.muted))),
              ),
              const SizedBox(height: 11),
              Center(
                child: SizedBox(
                  width: side,
                  height: side * wheelBox.height / wheelBox.width,
                  child: FittedBox(
                    child: RawGestureDetector(
                      gestures: {
                        _Grab: GestureRecognizerFactoryWithHandlers<_Grab>(() => _Grab(_canGrab), (_) {}),
                      },
                      child: Listener(
                        onPointerDown: _down,
                        onPointerMove: _move,
                        onPointerUp: _up,
                        onPointerCancel: _up,
                        child: Semantics(
                          image: true,
                          label: shown ? '돌림판, $_winName에 멈춤' : '돌림판',
                          child: PinWheel(
                            names: f.items,
                            angle: _angle,
                            flap: _flap,
                            textFade: _textFade,
                            win: _win,
                            lit: shown,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 280),
                curve: _ease,
                alignment: Alignment.topCenter,
                child: shown ? _card(p) : const SizedBox(width: double.infinity),
              ),
              const SizedBox(height: 16),
              _list(p, f, shown ? _winName : null),
            ],
          ),
        );
      },
    );
  }

  Widget _button(Palette p, int n) {
    if (n < 2) {
      return FilledButton.icon(onPressed: _addItems, icon: const Icon(Icons.add), label: const Text('후보 넣기'));
    }
    return FilledButton(
      onPressed: _busy ? null : _spin,
      style: FilledButton.styleFrom(
        disabledBackgroundColor: p.btn.withValues(alpha: 0.55),
        disabledForegroundColor: p.onBtn.withValues(alpha: 0.85),
      ),
      child: Text(_busy ? '돌리는 중' : (_phase == _Phase.result ? '다시 돌리기' : '돌리기')),
    );
  }

  Widget _card(Palette p) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: _ease,
      builder: (context, v, child) =>
          Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: child)),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 16),
        constraints: const BoxConstraints(minHeight: 104),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 2, offset: Offset(0, 1))],
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('뽑혔어요', style: TextStyle(fontSize: 14, color: p.muted)),
          const SizedBox(height: 2),
          Text(
            _winName,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: _winName.characters.length <= 6 ? 40 : 30,
              fontWeight: FontWeight.w800,
              height: 1.15,
              color: p.ink,
            ),
          ),
        ]),
      ),
    );
  }

  /// 후보 목록. 2열, 글자가 크거나 화면이 좁으면 1열. 이름은 자르지 않는다.
  Widget _list(Palette p, Folder f, String? win) {
    final narrow = MediaQuery.textScalerOf(context).scale(10) >= 13 || MediaQuery.sizeOf(context).width < 360;
    final cols = narrow ? 1 : 2;
    Widget item(int i) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Row(children: [
            _Dot(color: p.slots[i]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                f.items[i],
                style: TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  fontWeight: f.items[i] == win ? FontWeight.w700 : FontWeight.w500,
                  color: p.ink,
                ),
              ),
            ),
          ]),
        );
    return Column(children: [
      for (var i = 0; i < f.items.length; i += cols)
        Row(children: [
          for (var c = 0; c < cols; c++) ...[
            if (c > 0) const SizedBox(width: 10),
            Expanded(child: i + c < f.items.length ? item(i + c) : const SizedBox()),
          ],
        ]),
    ]);
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
            color: color, shape: BoxShape.circle, border: Border.all(color: const Color(0x38000000))),
      );
}

/// 판 둘레를 잡은 손가락은 판이 바로 가져간다(목록 스크롤과 다투지 않게). 가운데·바깥은 놓아준다.
class _Grab extends EagerGestureRecognizer {
  _Grab(this.ok);
  final bool Function(Offset) ok;

  @override
  bool isPointerAllowed(PointerDownEvent event) => ok(event.localPosition) && super.isPointerAllowed(event);
}
