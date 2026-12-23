import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The decisions behind swiping from Home to Recipients: how far the page follows a drag, and whether it settles open
/// or closed when the finger lifts. The iPhone's SwipeReveal.
abstract final class SwipeReveal {
  static const openFraction = 0.35;

  /// Logical pixels per second. A flick this fast settles the way it was going, however short it was.
  static const flickSpeed = 500.0;

  /// No bounce, so it reads the same with reduced motion on.
  static const settle = Duration(milliseconds: 320);

  /// 0 is Home, 1 is Recipients fully open.
  static double track({required bool startedOpen, required double dx, required double width}) {
    if (width <= 0) return startedOpen ? 1 : 0;
    return ((startedOpen ? 1.0 : 0.0) + dx / width).clamp(0.0, 1.0);
  }

  /// Whether Recipients ends open.
  static bool settlesOpen({required bool startedOpen, required double progress, required double velocity}) {
    if (velocity >= flickSpeed) return true;
    if (velocity <= -flickSpeed) return false;
    return startedOpen ? progress > 1 - openFraction : progress >= openFraction;
  }
}

/// Home with Recipients waiting off its left edge. Dragging toward the right edge pulls Recipients in under the
/// finger; dragging back, or Android's back gesture, returns to Home. A sideways scroll inside Home (the cards) keeps
/// its own drags. The iPhone's SwipeToRecipients.
class SwipeToRecipients extends StatefulWidget {
  const SwipeToRecipients({super.key, required this.isOpen, required this.home, required this.recipients});

  final ValueNotifier<bool> isOpen;
  final Widget home;

  /// Told whether any of Recipients is on screen, so it can play its entrance as soon as it starts to show.
  final Widget Function(bool isShown) recipients;

  @override
  State<SwipeToRecipients> createState() => _SwipeToRecipientsState();
}

class _SwipeToRecipientsState extends State<SwipeToRecipients> with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: SwipeReveal.settle,
    value: widget.isOpen.value ? 1 : 0,
  );
  bool? _startedOpen;
  double _dx = 0;

  @override
  void initState() {
    super.initState();
    widget.isOpen.addListener(_follow);
  }

  @override
  void didUpdateWidget(SwipeToRecipients old) {
    super.didUpdateWidget(old);
    if (old.isOpen != widget.isOpen) {
      old.isOpen.removeListener(_follow);
      widget.isOpen.addListener(_follow);
    }
  }

  @override
  void dispose() {
    widget.isOpen.removeListener(_follow);
    _progress.dispose();
    super.dispose();
  }

  /// Opened or closed from outside (the back gesture, a send that took the person Home): ease there.
  void _follow() {
    if (_startedOpen != null) return;
    final target = widget.isOpen.value ? 1.0 : 0.0;
    if (_progress.value == target) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = target;
    } else {
      _progress.animateTo(target, curve: Curves.easeInOut);
    }
  }

  void _start(DragStartDetails _) {
    _progress.stop();
    _startedOpen = widget.isOpen.value;
    _dx = 0;
  }

  void _update(DragUpdateDetails details, double width) {
    final startedOpen = _startedOpen;
    if (startedOpen == null) return;
    _dx += details.delta.dx;
    _progress.value = SwipeReveal.track(startedOpen: startedOpen, dx: _dx, width: width);
  }

  void _end(double velocity) {
    final startedOpen = _startedOpen;
    if (startedOpen == null) return;
    final open = SwipeReveal.settlesOpen(startedOpen: startedOpen, progress: _progress.value, velocity: velocity);
    if (open && !startedOpen) HapticFeedback.lightImpact();
    widget.isOpen.value = open;
    _startedOpen = null;
    _progress.animateTo(open ? 1 : 0, curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        return ValueListenableBuilder<bool>(
          valueListenable: widget.isOpen,
          builder: (context, isOpen, _) => PopScope(
            canPop: !isOpen,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) widget.isOpen.value = false;
            },
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: _start,
              onHorizontalDragUpdate: (details) => _update(details, width),
              onHorizontalDragEnd: (details) => _end(details.primaryVelocity ?? 0),
              onHorizontalDragCancel: () => _end(0),
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) {
                  final progress = _progress.value;
                  final shown = progress > 0 || isOpen;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: progress > 0,
                          child: ExcludeSemantics(
                            excluding: isOpen,
                            child: Opacity(
                              opacity: reduceMotion ? 1 - progress : 1,
                              child: Transform.translate(
                                offset: Offset(reduceMotion ? 0 : progress * width * 0.25, 0),
                                child: widget.home,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Visibility(
                          visible: shown,
                          maintainState: true,
                          child: ExcludeSemantics(
                            excluding: !isOpen,
                            child: Transform.translate(
                              offset: Offset(-(1 - progress) * width, 0),
                              child: widget.recipients(shown),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
