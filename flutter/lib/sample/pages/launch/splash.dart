// ignore_for_file: deprecated_member_use
part of '../rapid_kit_sample_pages.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({
    super.key,
    this.initialDebuggingCode,
    this.initialTargetDeviceId,
    this.initialAccessToken,
    @visibleForTesting this.initializeRapidKit,
    @visibleForTesting this.initializePush,
    @visibleForTesting this.authenticateToken,
    @visibleForTesting this.loginPageBuilder,
    @visibleForTesting this.homePageBuilder,
    @visibleForTesting this.log,
    @visibleForTesting this.initTimeout = const Duration(seconds: 15),
    @visibleForTesting this.authTimeout = const Duration(seconds: 15),
    @visibleForTesting this.pushInitTimeout = const Duration(seconds: 5),
    @visibleForTesting this.retryDelay = const Duration(seconds: 1),
    @visibleForTesting this.maxInitAttempts = 3,
    @visibleForTesting this.enableLifecycleLogging = true,
  });

  final String? initialDebuggingCode;
  final String? initialTargetDeviceId;
  final String? initialAccessToken;
  final Future<bool> Function()? initializeRapidKit;
  final Future<void> Function()? initializePush;
  final Future<Resp<VerifiedToken>> Function(String token)? authenticateToken;
  final WidgetBuilder? loginPageBuilder;
  final WidgetBuilder? homePageBuilder;
  final void Function(String message)? log;
  final Duration initTimeout;
  final Duration authTimeout;
  final Duration pushInitTimeout;
  final Duration retryDelay;
  final int maxInitAttempts;
  final bool enableLifecycleLogging;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends LifecycleAwareState<SplashPage> {
  static const String _startupLogTag = 'SplashStartup';

  @override
  void didPush() {
    if (!widget.enableLifecycleLogging) return;
    super.didPush();
  }

  @override
  void didPop() {
    if (!widget.enableLifecycleLogging) return;
    super.didPop();
  }

  @override
  void didPopNext() {
    if (!widget.enableLifecycleLogging) return;
    super.didPopNext();
  }

  @override
  void didPushNext() {
    if (!widget.enableLifecycleLogging) return;
    super.didPushNext();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enableLifecycleLogging) return;
    super.didChangeAppLifecycleState(state);
  }

  final Stopwatch _startupStopwatch = Stopwatch();
  var _attemptedCount = 0;
  var _terminated = false;
  var _initExhausted = false;
  var _sdkInitialized = false;
  String? _lastFailureReason;

  @override
  void initState() {
    super.initState();
    _startupStopwatch.start();
    _initializeRapidKit();
  }

  void _logStartup(String message) {
    final formatted = '[$_startupLogTag] $message';
    final customLogger = widget.log;
    if (customLogger != null) {
      customLogger(formatted);
      return;
    }
    debugPrint(formatted);
    if (_sdkInitialized) {
      try {
        Logging.i(_startupLogTag, message);
      } catch (_) {}
    }
  }

  Widget _buildLoginDestination(BuildContext context) {
    final builder = widget.loginPageBuilder;
    if (builder != null) {
      return builder(context);
    }
    return LoginPage(
        initialDebuggingCode: widget.initialDebuggingCode,
        initialTargetDeviceId: widget.initialTargetDeviceId);
  }

  Widget _buildHomeDestination(BuildContext context) {
    final builder = widget.homePageBuilder;
    if (builder != null) {
      return builder(context);
    }
    return HomePage(initialTargetDeviceId: widget.initialTargetDeviceId);
  }

  void _navigateToLogin(String reason) {
    if (!mounted) return;
    _logStartup(
        'stage=route_login reason=$reason total_ms=${_startupStopwatch.elapsedMilliseconds}');
    CenterLoading.hide(context);
    Navigator.push(
        context, MaterialPageRoute(builder: _buildLoginDestination));
  }

  void _navigateToHome() {
    if (!mounted) return;
    _logStartup(
        'stage=route_home total_ms=${_startupStopwatch.elapsedMilliseconds}');
    CenterLoading.hide(context);
    Navigator.push(
        context, MaterialPageRoute(builder: _buildHomeDestination));
  }

  Future<String?> _readLocalAccessTokenSafely() async {
    final injectedToken = widget.initialAccessToken?.trim();
    if (injectedToken != null && injectedToken.isNotEmpty) {
      try {
        await SharedPreferencesUtil.instance
            .setString(SampleConstants.storageKeyLoginToken, injectedToken);
      } catch (error) {
        _logStartup('stage=token_persist_failed reason=${error.runtimeType}');
      }
      return injectedToken;
    }
    try {
      return await SharedPreferencesUtil.instance
          .getString(SampleConstants.storageKeyLoginToken);
    } catch (error) {
      _logStartup('stage=token_load_failed reason=${error.runtimeType}');
      return null;
    }
  }

  Future<void> _removeLocalAccessTokenSafely() async {
    try {
      await SharedPreferencesUtil.instance
          .remove(SampleConstants.storageKeyLoginToken);
    } catch (error) {
      _logStartup('stage=token_remove_failed reason=${error.runtimeType}');
    }
  }

  Future<void> _loadLocalAccessToken() async {
    final tokenLoadStopwatch = Stopwatch()..start();
    final accessToken = await _readLocalAccessTokenSafely();
    tokenLoadStopwatch.stop();
    if (!mounted || _terminated) return;

    final hasToken = accessToken != null && accessToken.isNotEmpty;
    _logStartup(
        'stage=token_loaded has_token=$hasToken elapsed_ms=${tokenLoadStopwatch.elapsedMilliseconds}');
    if (!hasToken) {
      _navigateToLogin('no_token');
      return;
    }

    final authStopwatch = Stopwatch()..start();
    _logStartup('stage=auth_begin');
    Resp<VerifiedToken> resp;
    try {
      final authenticateFn = widget.authenticateToken ?? Authenticate.configure;
      resp = await authenticateFn(accessToken).timeout(widget.authTimeout);
    } on TimeoutException {
      authStopwatch.stop();
      _logStartup(
          'stage=auth_failed reason=timeout elapsed_ms=${authStopwatch.elapsedMilliseconds}');
      PushNotificationCoordinator.instance.handleAuthenticationInvalidated();
      _navigateToLogin('auth_timeout');
      return;
    } catch (error) {
      authStopwatch.stop();
      _logStartup(
          'stage=auth_failed reason=${error.runtimeType} elapsed_ms=${authStopwatch.elapsedMilliseconds}');
      PushNotificationCoordinator.instance.handleAuthenticationInvalidated();
      _navigateToLogin('auth_exception');
      return;
    }
    authStopwatch.stop();
    if (!mounted || _terminated) return;

    if (!resp.success) {
      _logStartup(
          'stage=auth_done success=false code=${resp.code} elapsed_ms=${authStopwatch.elapsedMilliseconds}');
      PushNotificationCoordinator.instance.handleAuthenticationInvalidated();
      await _removeLocalAccessTokenSafely();
      _navigateToLogin('auth_rejected');
      return;
    }

    _logStartup(
        'stage=auth_done success=true elapsed_ms=${authStopwatch.elapsedMilliseconds}');
    PushNotificationCoordinator.instance.handleAuthenticationSucceeded();
    _navigateToHome();
  }

  Future<void> _initializePushSafely() async {
    final pushStopwatch = Stopwatch()..start();
    try {
      final pushInitFn =
          widget.initializePush ?? PushNotificationCoordinator.instance.initialize;
      await pushInitFn().timeout(widget.pushInitTimeout);
      pushStopwatch.stop();
      _logStartup(
          'stage=push_init_done elapsed_ms=${pushStopwatch.elapsedMilliseconds}');
    } on TimeoutException {
      pushStopwatch.stop();
      _logStartup(
          'stage=push_init_failed reason=timeout elapsed_ms=${pushStopwatch.elapsedMilliseconds}');
    } catch (error) {
      pushStopwatch.stop();
      _logStartup(
          'stage=push_init_failed reason=${error.runtimeType} elapsed_ms=${pushStopwatch.elapsedMilliseconds}');
    }
  }

  Future<void> _initializeRapidKit() async {
    final initFn = widget.initializeRapidKit ?? RapidInitialize.init;
    while (true) {
      if (_terminated || !mounted) return;
      final attempt = _attemptedCount + 1;
      final attemptStopwatch = Stopwatch()..start();
      _logStartup('stage=init_begin attempt=$attempt');

      var success = false;
      String? failureReason;
      try {
        success = await initFn().timeout(widget.initTimeout);
        if (!success) {
          failureReason = 'init_returned_false';
        }
      } on TimeoutException {
        failureReason = 'timeout';
      } catch (error) {
        failureReason = '${error.runtimeType}';
      }
      attemptStopwatch.stop();

      if (success) {
        _sdkInitialized = true;
        _logStartup(
            'stage=init_done success=true attempt=$attempt elapsed_ms=${attemptStopwatch.elapsedMilliseconds}');
        break;
      }

      _logStartup(
          'stage=init_failed attempt=$attempt reason=${failureReason ?? 'unknown'} elapsed_ms=${attemptStopwatch.elapsedMilliseconds}');
      if (_terminated || !mounted) return;

      final reachedLimit = attempt >= widget.maxInitAttempts;
      setState(() {
        _attemptedCount = attempt;
        _lastFailureReason = failureReason;
        _initExhausted = reachedLimit;
      });
      if (reachedLimit) {
        _logStartup(
            'stage=init_exhausted attempts=$attempt reason=${failureReason ?? 'unknown'} total_ms=${_startupStopwatch.elapsedMilliseconds}');
        return;
      }
      await Future.delayed(widget.retryDelay);
    }

    if (_terminated || !mounted) return;
    await _initializePushSafely();
    if (_terminated || !mounted) return;
    await _loadLocalAccessToken();
  }

  void _onRetryInitTap() {
    if (!mounted) return;
    setState(() {
      _attemptedCount = 0;
      _initExhausted = false;
      _lastFailureReason = null;
      _terminated = false;
    });
    _initializeRapidKit();
  }

  void _onFallbackLoginTap() {
    _terminated = true;
    _navigateToLogin('manual_fallback');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const ValueKey('rapid-splash-page-root'),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (!_initExhausted)
                SpinKitPulse(
                  color: SampleThemeConfigure.colorPrimary,
                  size: 60,
                ),
              if (_initExhausted)
                Icon(
                  Icons.error_outline_rounded,
                  key: const ValueKey('rapid-splash-error-state'),
                  color: SampleThemeConfigure.colorPrimary,
                  size: 56,
                ),
              const SizedBox(height: 30.0),
              Text(
                _buildStatusMessage(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: SampleThemeConfigure.colorPrimary,
                  fontSize: 14.0,
                ),
              ),
              if (_initExhausted) const SizedBox(height: 28.0),
              if (_initExhausted) _buildRetryButton(),
              if (_initExhausted) const SizedBox(height: 12.0),
              if (_initExhausted) _buildFallbackLoginButton(),
              if (_attemptedCount >= 3 || _initExhausted)
                const SizedBox(height: 20.0),
              if (_attemptedCount >= 3 || _initExhausted) _buildLanButton(),
            ],
          ),
        ),
      ),
    );
  }

  String _buildStatusMessage() {
    if (_initExhausted) {
      final suffix =
          _lastFailureReason != null ? '\n失败原因：$_lastFailureReason' : '';
      return '初始化未完成（已重试$_attemptedCount次），请检查网络后重试$suffix';
    }
    if (_attemptedCount > 0) {
      return '初始化中，已经尝试$_attemptedCount次\n可能无法连接网络';
    }
    return '';
  }

  Widget _buildRetryButton() {
    return ElevatedButton(
      key: const ValueKey('rapid-splash-retry-action'),
      onPressed: _onRetryInitTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: SampleThemeConfigure.colorPrimary,
        foregroundColor: SampleThemeConfigure.colorForeground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 14),
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
      child: const Text('重试初始化'),
    );
  }

  Widget _buildFallbackLoginButton() {
    return OutlinedButton(
      key: const ValueKey('rapid-splash-login-fallback-action'),
      onPressed: _onFallbackLoginTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: SampleThemeConfigure.colorPrimary,
        side: BorderSide(color: SampleThemeConfigure.colorPrimary),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 14),
      ),
      child: const Text('进入登录页'),
    );
  }

  void _onLanPreviewTap(BuildContext context) async {
    bool locationPermissionGranted =
        await RuntimePermissions.accessGranted(PermissionType.location);
    if (!context.mounted) return;
    if (!locationPermissionGranted) {
      SnackTips.show(context, "授予定位权限后，再次点击");
      await RuntimePermissions.requestAccess(PermissionType.location);
      return;
    }
    if (!context.mounted) return;
    _terminated = true;
    Navigator.push(context,
        MaterialPageRoute(builder: (context) => const LanPreviewGuidePage()));
  }

  Widget _buildLanButton() {
    return ElevatedButton(
      onPressed: () => _onLanPreviewTap(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: SampleThemeConfigure.colorPrimary,
        foregroundColor: SampleThemeConfigure.colorForeground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 16),
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
      child: const Text('或者，使用局域网预览'),
    );
  }
}
