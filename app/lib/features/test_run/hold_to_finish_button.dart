import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/spec_config.dart';
import '../../core/theme/app_colors.dart';

/// "Testi Bitir": fires only after being held for
/// [SpecConfig.finishHoldDuration]; a bar fills while it is held and
/// empties when released early (s4-live-test.md item 6, MD-5).
class HoldToFinishButton extends StatefulWidget {
  const HoldToFinishButton({
    super.key,
    required this.onFinished,
    this.label = 'Testi Bitir',
  });

  final VoidCallback onFinished;
  final String label;

  @override
  State<HoldToFinishButton> createState() => _HoldToFinishButtonState();
}

class _HoldToFinishButtonState extends State<HoldToFinishButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: SpecConfig.finishHoldDuration,
  )..addStatusListener(_onStatus);

  bool _fired = false;
  int _pointers = 0;

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_fired) {
      _fired = true;
      widget.onFinished();
    }
  }

  void _down(PointerDownEvent _) {
    _pointers++;
    if (!_fired && _pointers == 1) {
      _hold.forward(from: 0);
    }
  }

  void _release(PointerEvent _) {
    _pointers = _pointers > 0 ? _pointers - 1 : 0;
    if (!_fired && _pointers == 0) {
      _hold.stop();
      _hold.value = 0;
    }
  }

  @override
  void dispose() {
    _hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final StatusColors colors = Theme.of(context).extension<StatusColors>()!;
    final String seconds = formatSeconds(SpecConfig.finishHoldDuration)
        .replaceAll(' s', ' saniye');
    return Semantics(
      container: true,
      button: true,
      label: '${widget.label}, bitirmek için $seconds basılı tutun',
      onLongPress: () {
        if (!_fired) {
          _fired = true;
          widget.onFinished();
        }
      },
      excludeSemantics: true,
      child: Listener(
        onPointerDown: _down,
        onPointerUp: _release,
        onPointerCancel: _release,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: ColoredBox(color: colors.danger.withValues(alpha: 0.25)),
                ),
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _hold,
                    builder: (BuildContext context, Widget? _) =>
                        FractionallySizedBox(
                      key: const Key('finishProgress'),
                      alignment: Alignment.centerLeft,
                      widthFactor: _hold.value,
                      child: ColoredBox(color: colors.danger),
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Center(
                    child: Text(
                      '${widget.label} (basılı tut)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFFFFFFF),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
