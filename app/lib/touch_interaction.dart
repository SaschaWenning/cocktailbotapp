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
      if (_scrolling || _afterScroll)
        GestureBinding.instance.cancelPointer(event.pointer);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      // cancelPointer creates a synthetic cancel event; ignore unknown IDs.
      if (!_activeTouches.remove(event.pointer)) return;
      if (_activeTouches.isEmpty) {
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
  });
  final VoidCallback? onTap;
  final Widget child;
  final String? label;

  @override
  State<DeliberateTap> createState() => _DeliberateTapState();
}

class _DeliberateTapState extends State<DeliberateTap> {
  int? _pointer;
  Offset? _origin;
  bool _valid = false;
  bool _released = false;
  VoidCallback? _action;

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
    onTap: widget.onTap,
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
                final action = _released && _valid ? _action : null;
                _cancel();
                action?.call();
              },
        child: widget.child,
      ),
    ),
  );
}
