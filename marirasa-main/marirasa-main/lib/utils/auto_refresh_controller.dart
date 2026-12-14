import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:ui_marirasa/data/api_client.dart';

/// Mengelola refresh otomatis berbasis timer (hanya saat API online aktif)
/// dan lifecycle aplikasi ([AppLifecycleState.resumed]).
class AutoRefreshController with WidgetsBindingObserver {
  final Duration interval;
  final Future<void> Function() onRefresh;
  final bool Function() _shouldPoll;

  Timer? _timer;
  bool _started = false;
  bool _isActive = true;
  bool _disposed = false;
  bool _inFlight = false;

  AutoRefreshController({
    required this.interval,
    required this.onRefresh,
    bool Function()? shouldPoll,
  }) : _shouldPoll =
           shouldPoll ??
           (() =>
               ApiClient.instance.isEnabled &&
               ApiClient.instance.token != null);

  bool get hasActiveTimer => _timer?.isActive ?? false;

  void start({bool refreshImmediately = false}) {
    if (_disposed) return;
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addObserver(this);
    }
    _restartTimer();
    if (refreshImmediately) {
      unawaited(triggerRefresh());
    }
  }

  void setActive(bool active, {bool refreshImmediately = false}) {
    if (_disposed) return;
    _isActive = active;
    if (active) {
      _restartTimer();
      if (refreshImmediately) {
        unawaited(triggerRefresh());
      }
    } else {
      _cancelTimer();
    }
  }

  Future<void> triggerRefresh() async {
    if (_disposed || _inFlight || !_shouldPoll()) return;
    _inFlight = true;
    try {
      await onRefresh();
    } catch (_) {
      // Abaikan kegagalan jaringan latar belakang agar UI tetap stabil.
    } finally {
      _inFlight = false;
    }
  }

  void _restartTimer() {
    _cancelTimer();
    if (_disposed || !_started || !_isActive || !_shouldPoll()) return;
    _timer = Timer.periodic(interval, (_) {
      unawaited(triggerRefresh());
    });
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_disposed) return;
    if (state == AppLifecycleState.resumed) {
      _restartTimer();
      if (_isActive) {
        unawaited(triggerRefresh());
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _cancelTimer();
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _cancelTimer();
    if (_started) {
      WidgetsBinding.instance.removeObserver(this);
    }
  }
}
