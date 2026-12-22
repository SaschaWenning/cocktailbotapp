import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A touch can be followed by an emulated mouse click at an old cursor position.
/// Share suppression across controls, including when a touch opens a new route.
class TouchInteractionScope extends StatefulWidget {
  const TouchInteractionScope({super.key, required this.child});
  final Widget child;

  @override
  State<TouchInteractionScope> createState() => _TouchInteractionScopeState();
}

class _TouchInteractionScopeState extends State<TouchInteractionScope> {
  Timer? _mouseDelay;
  Timer? _scrollDelay;
  bool _recentTouch = false;
  bool _scrolling = false;
  bool _afterScroll = false;
  final _activeTouches = <int>{};
  final _scrollVetoes = <int, _ScrollTapVeto>{};
  final _contactVetoes = <int, _ScrollTapVeto>{};
  // A rejected contact never becomes valid again, even if its up is late or
  // missing. It must not keep NEW contacts locked until the device releases it.
  final _rejectedContacts = <int>{};

  void _observe(PointerEvent event) {
    if (event.kind != PointerDeviceKind.touch &&
        event.kind != PointerDeviceKind.stylus &&
        event.kind != PointerDeviceKind.invertedStylus) {
      if (event is PointerDownEvent &&
          event.kind == PointerDeviceKind.mouse &&
          _recentTouch)
        GestureBinding.instance.cancelPointer(event.pointer);
      return;
    }
    if (event is PointerDownEvent) {
      _activeTouches.add(event.pointer);
      _recentTouch = true;
      _mouseDelay?.cancel();
      // QDtech can report a second, distant contact during a one-finger tap.
      // Veto both actions immediately, then cancel their Flutter sequences.
      // Rejecting an arena entry alone leaves recognizers defunct until the
      // physical up; a held phantom contact could otherwise stall new input.
      final contactVeto = _ScrollTapVeto(event.position);
      contactVeto.entry = GestureBinding.instance.gestureArena.add(
        event.pointer,
        contactVeto,
      );
      _contactVetoes[event.pointer] = contactVeto;
      final liveContacts = _activeTouches.difference(_rejectedContacts);
      if (liveContacts.length > 1) {
        _rejectedContacts.addAll(liveContacts);
        for (final pointer in liveContacts) {
          _contactVetoes[pointer]?.entry.resolve(GestureDisposition.accepted);
          GestureBinding.instance.cancelPointer(pointer);
        }
      }
      // Never cancel a fresh finger down during inertia/cooldown: it may be
      // the start of the reverse drag. Guard actions, not the scroll pointer.
      if (_scrolling || _afterScroll) {
        final veto = _ScrollTapVeto(event.position);
        veto.entry = GestureBinding.instance.gestureArena.add(
          event.pointer,
          veto,
        );
        _scrollVetoes[event.pointer] = veto;
      }
    } else if (event is PointerMoveEvent) {
      final veto = _scrollVetoes[event.pointer];
      if (veto != null && (event.position - veto.origin).distance > 10) {
        veto.entry.resolve(GestureDisposition.rejected);
        _scrollVetoes.remove(event.pointer);
      }
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _contactVetoes
          .remove(event.pointer)
          ?.entry
          .resolve(
            _rejectedContacts.contains(event.pointer)
                ? GestureDisposition.accepted
                : GestureDisposition.rejected,
          );
      // Listener dispatch precedes recognizers' pointer-router callbacks. Veto
      // only a stationary post-scroll tap, before any nested button sees up.
      _scrollVetoes
          .remove(event.pointer)
          ?.entry
          .resolve(
            event is PointerUpEvent
                ? GestureDisposition.accepted
                : GestureDisposition.rejected,
          );
      // cancelPointer creates a synthetic cancel event; ignore unknown IDs.
      if (!_activeTouches.remove(event.pointer)) return;
      _recentTouch = true;
      _rejectedContacts.remove(event.pointer);
      if (_activeTouches.difference(_rejectedContacts).isEmpty) {
        _mouseDelay?.cancel();
        _mouseDelay = Timer(
          const Duration(milliseconds: 600),
          () => _recentTouch = false,
        );
      }
    }
  }

  bool _observeScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical ||
        notification.context?.findAncestorWidgetOfExactType<EditableText>() !=
            null)
      return false;
    if ((notification is ScrollStartNotification &&
            notification.dragDetails != null) ||
        (notification is ScrollUpdateNotification &&
            notification.dragDetails != null)) {
      _scrolling = true;
      _afterScroll = true;
      _scrollDelay?.cancel();
    } else if (notification is ScrollEndNotification && _scrolling) {
      _scrolling = false;
      _scrollDelay?.cancel();
      _scrollDelay = Timer(
        const Duration(milliseconds: 350),
        () => _afterScroll = false,
      );
    }
    return false;
  }

  @override
  void dispose() {
    _mouseDelay?.cancel();
    _scrollDelay?.cancel();
    for (final veto in _scrollVetoes.values) {
      veto.entry.resolve(GestureDisposition.rejected);
    }
    for (final veto in _contactVetoes.values) {
      veto.entry.resolve(GestureDisposition.rejected);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _TouchInteractionData(
    state: this,
    child: NotificationListener<ScrollNotification>(
      onNotification: _observeScroll,
      child: Listener(
        onPointerDown: _observe,
        onPointerMove: _observe,
        onPointerUp: _observe,
        onPointerCancel: _observe,
        child: widget.child,
      ),
    ),
  );
}

class _ScrollTapVeto implements GestureArenaMember {
  _ScrollTapVeto(this.origin);
  final Offset origin;
  late final GestureArenaEntry entry;
  @override
  void acceptGesture(int pointer) {}
  @override
  void rejectGesture(int pointer) {}
}

class _TouchInteractionData extends InheritedWidget {
  const _TouchInteractionData({required this.state, required super.child});
  final _TouchInteractionScopeState state;
  @override
  bool updateShouldNotify(_TouchInteractionData oldWidget) => false;
}

/// Keeps normal Flutter gesture arbitration, with a stricter movement threshold
/// and release bounds. Raw pointer observation never consumes scroll gestures.
class DeliberateTap extends StatefulWidget {
  const DeliberateTap({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.activationDelay = Duration.zero,
  });
  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  final Duration activationDelay;

  @override
  State<DeliberateTap> createState() => _DeliberateTapState();
}

class _DeliberateTapState extends State<DeliberateTap> {
  int? _pointer;
  Offset? _origin;
  bool _valid = false;
  bool _released = false;
  VoidCallback? _action;
  Timer? _entryTimer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _ready = widget.activationDelay == Duration.zero;
    if (!_ready)
      _entryTimer = Timer(widget.activationDelay, () => _ready = true);
  }

  @override
  void dispose() {
    _entryTimer?.cancel();
    super.dispose();
  }

  bool get _blocked {
    final scope = context
        .getInheritedWidgetOfExactType<_TouchInteractionData>();
    return !_ready ||
        scope?.state._scrolling == true ||
        scope?.state._afterScroll == true;
  }

  void _down(PointerDownEvent event) {
    if (_pointer != null) {
      _valid = false;
      return;
    }
    final scope = context
        .getInheritedWidgetOfExactType<_TouchInteractionData>();
    _pointer = event.pointer;
    _origin = event.position;
    _action = widget.onTap;
    _released = false;
    _valid =
        widget.onTap != null &&
        !_blocked &&
        !(event.kind == PointerDeviceKind.mouse &&
            scope?.state._recentTouch == true);
  }

  void _move(PointerEvent event) {
    if (event.pointer == _pointer && (event.position - _origin!).distance > 10)
      _valid = false;
  }

  void _up(PointerUpEvent event) {
    if (event.pointer != _pointer) return;
    _move(event);
    final box = context.findRenderObject() as RenderBox?;
    _released =
        _valid &&
        box != null &&
        (Offset.zero & box.size).contains(box.globalToLocal(event.position));
    _pointer = null;
  }

  void _cancel() {
    _valid = false;
    _released = false;
    _pointer = null;
    _action = null;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    onTap: widget.onTap == null
        ? null
        : () {
            if (!_blocked) widget.onTap?.call();
          },
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _up,
      onPointerCancel: (_) => _cancel(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapCancel: _cancel,
        onTap: widget.onTap == null
            ? null
            : () {
                final action = _released && _valid && !_blocked
                    ? _action
                    : null;
                _cancel();
                action?.call();
              },
        child: widget.child,
      ),
    ),
  );
}

/// A normal styled button whose nested recognizer cannot bypass the strict tap
/// guard. Every activation must start and finish here after the entry delay.
class GuardedAction extends StatelessWidget {
  const GuardedAction({
    super.key,
    required this.onTap,
    required this.child,
    this.activationDelay = Duration.zero,
    this.label,
  });
  final VoidCallback? onTap;
  final Widget child;
  final Duration activationDelay;
  final String? label;

  @override
  Widget build(BuildContext context) => DeliberateTap(
    onTap: onTap,
    activationDelay: activationDelay,
    label: label,
    child: ExcludeSemantics(child: AbsorbPointer(child: child)),
  );
}
