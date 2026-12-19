import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import 'fliq_icon.dart';

/// Slide to send, the way the iPhone confirms a payment: the thumb travels to the end, a light tap of haptics says it
/// caught, and the action starts there. While it works the thumb stays at the end with a spinner. When it stops
/// working without succeeding, the thumb slides back for another go.
class SwipeToSend extends StatefulWidget {
  const SwipeToSend({
    super.key,
    required this.title,
    required this.onSlid,
    this.workingTitle = 'Sending',
    this.isWorking = false,
    this.isEnabled = true,
    this.onProgress,
  });

  static const height = 60.0;
  static const inset = 5.0;

  final String title;
  final String workingTitle;
  final bool isWorking;
  final bool isEnabled;
  final VoidCallback onSlid;

  /// How far the thumb has travelled, 0 to 1, for screens that react to the slide.
  final ValueChanged<double>? onProgress;

  @override
  State<SwipeToSend> createState() => _SwipeToSendState();
}

class _SwipeToSendState extends State<SwipeToSend> with SingleTickerProviderStateMixin {
  late final _offset = AnimationController(vsync: this, upperBound: double.infinity, lowerBound: 0);
  var _caught = false;
  var _dragging = false;
  double _travel = 1;
  Timer? _settle;

  @override
  void initState() {
    super.initState();
    _offset.addListener(() => widget.onProgress?.call(_progress));
  }

  double get _progress => (_shown / _travel).clamp(0.0, 1.0);
  double get _shown => widget.isWorking ? _travel : _offset.value;

  @override
  void didUpdateWidget(SwipeToSend old) {
    super.didUpdateWidget(old);
    if (old.isWorking && !widget.isWorking) _reset();
  }

  @override
  void dispose() {
    _settle?.cancel();
    _offset.dispose();
    super.dispose();
  }

  bool get _live => widget.isEnabled && !widget.isWorking && !_caught;

  void _update(DragUpdateDetails details) {
    if (!_live) return;
    _offset.value = (_offset.value + details.delta.dx).clamp(0.0, _travel);
  }

  void _end(DragEndDetails _) {
    setState(() => _dragging = false);
    if (!_live) return;
    if (_offset.value >= _travel * 0.85) {
      _offset.animateTo(_travel, duration: const Duration(milliseconds: 150), curve: Curves.easeOut);
      setState(() => _caught = true);
      HapticFeedback.mediumImpact();
      widget.onSlid();
      // The action may finish, or be cancelled, before isWorking ever turns true.
      _settle?.cancel();
      _settle = Timer(const Duration(milliseconds: 400), () {
        if (mounted && !widget.isWorking) _reset();
      });
    } else {
      _reset();
    }
  }

  void _reset() {
    if (!mounted) return;
    setState(() => _caught = false);
    _offset.animateTo(0, duration: const Duration(milliseconds: 450), curve: Curves.easeOutBack);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: widget.title,
      onTap: widget.isEnabled && !widget.isWorking ? widget.onSlid : null,
      child: SizedBox(
        height: SwipeToSend.height,
        child: LayoutBuilder(
          builder: (context, box) {
            const thumb = SwipeToSend.height - SwipeToSend.inset * 2;
            _travel = (box.maxWidth - thumb - SwipeToSend.inset * 2).clamp(1.0, double.infinity);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => setState(() => _dragging = true),
              onHorizontalDragUpdate: _update,
              onHorizontalDragEnd: _end,
              onHorizontalDragCancel: () => _end(DragEndDetails()),
              child: AnimatedBuilder(
                animation: _offset,
                builder: (context, _) {
                  final shown = _shown;
                  final progress = _progress;
                  final working = widget.isWorking || _caught;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: c.glassFill,
                            shape: StadiumBorder(side: BorderSide(color: c.glassStroke)),
                          ),
                        ),
                      ),
                      if (widget.isEnabled)
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: shown + thumb + SwipeToSend.inset * 2,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              shape: const StadiumBorder(),
                              gradient: LinearGradient(colors: [c.wash(0.06), c.wash(0.16 + 0.22 * progress)]),
                            ),
                          ),
                        ),
                      Positioned.fill(
                        left: thumb,
                        child: Center(
                          child: ImageFiltered(
                            enabled: progress > 0.01,
                            imageFilter: ui.ImageFilter.blur(sigmaX: progress * 4, sigmaY: progress * 4),
                            child: Text(
                              working ? widget.workingTitle : widget.title,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: c.textPrimary.withValues(alpha: widget.isEnabled ? 1 - progress : 0.4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: SwipeToSend.inset + shown,
                        top: SwipeToSend.inset,
                        child: AnimatedScale(
                          scale: _dragging ? 1.06 : 1,
                          duration: const Duration(milliseconds: 200),
                          child: Container(
                            width: thumb,
                            height: thumb,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.isEnabled ? c.inverse : c.wash(0.2),
                            ),
                            alignment: Alignment.center,
                            child: working
                                ? SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: c.onInverse),
                                  )
                                : FliqIcon(
                                    'arrow.right',
                                    size: 22,
                                    color: widget.isEnabled ? c.onInverse : c.textTertiary,
                                  ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
