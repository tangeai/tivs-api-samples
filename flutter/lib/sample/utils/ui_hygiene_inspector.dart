part of 'rapid_kit_sample_util.dart';

class UiHygieneSnapshot {
  final int errorCount;
  final int overflowCount;
  final int routePushCount;
  final int routePopCount;
  final int activeRouteDepth;
  final List<String> errors;

  const UiHygieneSnapshot({
    required this.errorCount,
    required this.overflowCount,
    required this.routePushCount,
    required this.routePopCount,
    required this.activeRouteDepth,
    required this.errors,
  });

  bool get isClean => errorCount == 0 && overflowCount == 0;

  Map<String, Object?> toJson() => {
        'error_count': errorCount,
        'overflow_count': overflowCount,
        'route_push_count': routePushCount,
        'route_pop_count': routePopCount,
        'active_route_depth': activeRouteDepth,
        'is_clean': isClean,
        'errors': errors,
      };
}

class UiHygieneInspector extends NavigatorObserver {
  UiHygieneInspector._();

  static final UiHygieneInspector instance = UiHygieneInspector._();

  final List<String> _errors = <String>[];
  int _overflowCount = 0;
  int _routePushCount = 0;
  int _routePopCount = 0;
  int _activeRouteDepth = 0;
  bool _attached = false;
  FlutterExceptionHandler? _previousErrorHandler;

  void attach() {
    if (_attached) return;
    _attached = true;
    _previousErrorHandler = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      recordError(details.exceptionAsString());
      _previousErrorHandler?.call(details);
    };
  }

  void detach() {
    if (!_attached) return;
    FlutterError.onError = _previousErrorHandler;
    _previousErrorHandler = null;
    _attached = false;
  }

  void recordError(String message) {
    final normalized = message.trim();
    if (normalized.isEmpty) return;
    if (normalized.contains('RenderFlex overflowed') ||
        normalized.contains('overflowed by')) {
      _overflowCount += 1;
    }
    if (_errors.length < 32) {
      _errors.add(normalized);
    }
  }

  void reset() {
    _errors.clear();
    _overflowCount = 0;
    _routePushCount = 0;
    _routePopCount = 0;
    _activeRouteDepth = 0;
  }

  UiHygieneSnapshot snapshot() => UiHygieneSnapshot(
        errorCount: _errors.length,
        overflowCount: _overflowCount,
        routePushCount: _routePushCount,
        routePopCount: _routePopCount,
        activeRouteDepth: _activeRouteDepth,
        errors: List<String>.unmodifiable(_errors),
      );

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _routePushCount += 1;
    _activeRouteDepth += 1;
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _routePopCount += 1;
    if (_activeRouteDepth > 0) {
      _activeRouteDepth -= 1;
    }
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    if (_activeRouteDepth > 0) {
      _activeRouteDepth -= 1;
    }
  }
}
