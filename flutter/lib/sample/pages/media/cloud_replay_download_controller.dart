part of '../rapid_kit_sample_pages.dart';

enum CloudReplayDownloadPhase {
  idle,
  starting,
  downloading,
  cancelling,
}

class CloudReplayDownloadController {
  static const Duration defaultPostCancelCooldown = Duration(milliseconds: 500);

  final Duration _postCancelCooldown;
  CloudReplayDownloadPhase _phase = CloudReplayDownloadPhase.idle;
  int _sessionCounter = 0;
  int? _activeSessionId;
  int _cancelToken = 0;
  String? _recordKey;
  double _totalProgress = 0;
  final Set<int> _completedCameras = <int>{};
  final Map<int, double> _cameraProgress = <int, double>{};
  Timer? _cancelCooldownTimer;
  bool _disposed = false;

  CloudReplayDownloadController({
    Duration postCancelCooldown = defaultPostCancelCooldown,
  }) : _postCancelCooldown = postCancelCooldown;

  CloudReplayDownloadPhase get phase => _phase;
  bool get isBusy => _phase != CloudReplayDownloadPhase.idle;
  bool get isCancelling => _phase == CloudReplayDownloadPhase.cancelling;
  bool get canCancel => _phase == CloudReplayDownloadPhase.downloading;
  String? get recordKey => _recordKey;
  double get totalProgress => _totalProgress;
  int? get activeSessionId => _activeSessionId;

  bool isCurrentRecord(String key) => isBusy && _recordKey == key;

  bool isActive(int sessionId) =>
      !_disposed &&
      _activeSessionId == sessionId &&
      (_phase == CloudReplayDownloadPhase.starting ||
          _phase == CloudReplayDownloadPhase.downloading);

  int? beginStarting(String recordKey) {
    if (_disposed || _phase != CloudReplayDownloadPhase.idle) {
      return null;
    }
    _cancelCooldownTimer?.cancel();
    _cancelCooldownTimer = null;
    final sessionId = ++_sessionCounter;
    _activeSessionId = sessionId;
    _phase = CloudReplayDownloadPhase.starting;
    _recordKey = recordKey;
    _totalProgress = 0;
    _completedCameras.clear();
    _cameraProgress.clear();
    return sessionId;
  }

  bool markDownloading(int sessionId) {
    if (_disposed ||
        _phase != CloudReplayDownloadPhase.starting ||
        _activeSessionId != sessionId) {
      return false;
    }
    _phase = CloudReplayDownloadPhase.downloading;
    return true;
  }

  double? updateProgress(
    int sessionId,
    int cameraIndex,
    double progress,
    int cameraCount,
  ) {
    if (!isActive(sessionId) || cameraCount <= 0) {
      return null;
    }
    _cameraProgress[cameraIndex] = progress;
    final total = _cameraProgress.values.fold<double>(
          0,
          (sum, value) => sum + value,
        ) /
        cameraCount;
    _totalProgress = total.clamp(0.0, 1.0);
    return _totalProgress;
  }

  bool markCameraCompleted(int sessionId, int cameraIndex, int cameraCount) {
    if (!isActive(sessionId) || cameraCount <= 0) {
      return false;
    }
    _completedCameras.add(cameraIndex);
    return _completedCameras.length == cameraCount;
  }

  int? beginCancelling() {
    if (_disposed || _phase != CloudReplayDownloadPhase.downloading) {
      return null;
    }
    _cancelCooldownTimer?.cancel();
    _cancelCooldownTimer = null;
    _activeSessionId = null;
    _phase = CloudReplayDownloadPhase.cancelling;
    _totalProgress = 0;
    _completedCameras.clear();
    _cameraProgress.clear();
    return ++_cancelToken;
  }

  void scheduleCancelCooldown(int cancelToken, VoidCallback onFinished) {
    if (_disposed ||
        _phase != CloudReplayDownloadPhase.cancelling ||
        cancelToken != _cancelToken) {
      return;
    }
    _cancelCooldownTimer?.cancel();
    if (_postCancelCooldown <= Duration.zero) {
      if (finishCancelling(cancelToken)) {
        onFinished();
      }
      return;
    }
    _cancelCooldownTimer = Timer(_postCancelCooldown, () {
      if (finishCancelling(cancelToken)) {
        onFinished();
      }
    });
  }

  bool finishCancelling(int cancelToken) {
    if (_disposed ||
        _phase != CloudReplayDownloadPhase.cancelling ||
        cancelToken != _cancelToken) {
      return false;
    }
    _cancelCooldownTimer?.cancel();
    _cancelCooldownTimer = null;
    _resetToIdle();
    return true;
  }

  bool abortStarting(int sessionId) {
    if (_disposed ||
        _phase != CloudReplayDownloadPhase.starting ||
        _activeSessionId != sessionId) {
      return false;
    }
    _resetToIdle();
    return true;
  }

  Future<void> runStartingSession({
    required int sessionId,
    required Future<void> Function(VoidCallback markNativeStarted) action,
    required VoidCallback onCleanupNative,
    required void Function(Object error) onError,
  }) async {
    var nativeStarted = false;
    try {
      await action(() => nativeStarted = true);
    } catch (error) {
      if (abortStarting(sessionId)) {
        if (nativeStarted) {
          onCleanupNative();
        }
        onError(error);
      }
    }
  }

  bool complete(int sessionId) {
    if (!isActive(sessionId)) {
      return false;
    }
    _resetToIdle();
    return true;
  }

  bool fail(int sessionId) {
    if (!isActive(sessionId)) {
      return false;
    }
    _resetToIdle();
    return true;
  }

  void dispose() {
    _disposed = true;
    _cancelCooldownTimer?.cancel();
    _cancelCooldownTimer = null;
    _activeSessionId = null;
    _phase = CloudReplayDownloadPhase.idle;
    _recordKey = null;
    _totalProgress = 0;
    _completedCameras.clear();
    _cameraProgress.clear();
  }

  void _resetToIdle() {
    _activeSessionId = null;
    _phase = CloudReplayDownloadPhase.idle;
    _recordKey = null;
    _totalProgress = 0;
    _completedCameras.clear();
    _cameraProgress.clear();
  }
}
