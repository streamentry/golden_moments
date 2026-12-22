import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:golden_moments/features/telemetry/app_telemetry.dart';

/// Tells [AppTelemetry] when the app is in front, and keeps a once-a-minute
/// beat while it is. It draws nothing of its own and does nothing when
/// telemetry is unavailable or off.
class TelemetryLifecycle extends StatefulWidget {
  const new({
    required this.telemetry,
    required this.child,
    this.heartbeat = const Duration(minutes: 1),
    super.key,
  });

  final AppTelemetry telemetry;
  final Widget child;
  final Duration heartbeat;

  @override
  State<TelemetryLifecycle> createState() => _TelemetryLifecycleState();
}

class _TelemetryLifecycleState extends State<TelemetryLifecycle>
    with WidgetsBindingObserver {
  Timer? _beat;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) _enter();
  }

  void _enter() {
    widget.telemetry.onForeground();
    _beat ??= Timer.periodic(widget.heartbeat, (_) {
      widget.telemetry.onHeartbeat();
    });
  }

  void _leave() {
    _beat?.cancel();
    _beat = null;
    widget.telemetry.onBackground();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _enter();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _leave();
      // A call, the control centre or a system sheet: still in front.
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _beat?.cancel();
    widget.telemetry.onBackground();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
