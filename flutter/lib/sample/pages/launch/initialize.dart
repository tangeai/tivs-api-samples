part of '../rapid_kit_sample_pages.dart';

class RapidInitialize {
  RapidInitialize._();

  static Environment resolveEnvironment(int? apiEnv, {void Function(String)? log}) {
    if (apiEnv == null) {
      return Environment.release;
    }
    if (apiEnv < 0 || apiEnv >= Environment.values.length) {
      final sink = log ?? debugPrint;
      sink(
          '[RapidInitialize] stage=config_clamp key=${SampleConstants.storageKeyAppConfigApiEnv} invalid_index=$apiEnv fallback=${Environment.release.name}');
      return Environment.release;
    }
    return Environment.values[apiEnv];
  }

  static Future<String?> _readString(String key, void Function(String) log) async {
    try {
      return await SharedPreferencesUtil.instance.getString(key);
    } catch (error) {
      log('[RapidInitialize] stage=prefs_fallback key=$key type=String error=${error.runtimeType}');
      return null;
    }
  }

  static Future<int?> _readInt(
    String key,
    void Function(String) log, [
    int defaultValue = 0,
  ]) async {
    try {
      return await SharedPreferencesUtil.instance.getInt(key, defaultValue);
    } catch (error) {
      log('[RapidInitialize] stage=prefs_fallback key=$key type=Int error=${error.runtimeType}');
      return null;
    }
  }

  static Future<bool?> _readBool(String key, void Function(String) log) async {
    try {
      return await SharedPreferencesUtil.instance.getBool(key);
    } catch (error) {
      log('[RapidInitialize] stage=prefs_fallback key=$key type=Bool error=${error.runtimeType}');
      return null;
    }
  }

  static Future<bool> init({
    @visibleForTesting Future<bool> Function(Configurations)? initializeKit,
    @visibleForTesting Future<void> Function(bool)? setNetworkLogging,
    @visibleForTesting void Function(int)? applyMuxMode,
    @visibleForTesting void Function(String)? log,
  }) async {
    final logSink = log ?? debugPrint;
    final totalStopwatch = Stopwatch()..start();
    final prefsStopwatch = Stopwatch()..start();

    String appId = SampleConstants.defaultRapidAppID;
    String packageName = SampleConstants.defaultRapidPackageName;

    String? localAppId = await _readString(SampleConstants.storageKeyAppConfigAppId, logSink);
    String? localPackageName =
        await _readString(SampleConstants.storageKeyAppConfigPackageName, logSink);
    int? localApiEnv = await _readInt(SampleConstants.storageKeyAppConfigApiEnv, logSink);

    if (localAppId?.isNotEmpty == true) {
      appId = localAppId!;
    }
    if (localPackageName?.isNotEmpty == true) {
      packageName = localPackageName!;
    }

    final environment = resolveEnvironment(localApiEnv, log: logSink);

    int localRuntimeLoggingEnableValue =
        (await _readInt(SampleConstants.storageKeyAppConfigRuntimeLogging, logSink) ??
            SampleConstants.switchOffValue);
    bool runtimeLoggingEnable = localRuntimeLoggingEnableValue == SampleConstants.switchOnValue;

    int httpLoggingEnableValue =
        (await _readInt(SampleConstants.storageKeyAppConfigHttpLogging, logSink) ??
            SampleConstants.switchOffValue);
    bool httpLoggingEnable = httpLoggingEnableValue == SampleConstants.switchOnValue;

    int intercom16kSamplingEnableValue =
        (await _readInt(SampleConstants.storageKeyAppConfigIntercom16kSampling, logSink) ??
            SampleConstants.switchOffValue);
    SampleConstants.intercom16kSamplingEnabled =
        intercom16kSamplingEnableValue == SampleConstants.switchOnValue;

    int tgrtcTcpModeEnableValue =
        (await _readInt(SampleConstants.storageKeyAppConfigTgrtcTcpMode, logSink) ??
            SampleConstants.switchOffValue);
    SampleConstants.tgrtcTcpModeEnabled = tgrtcTcpModeEnableValue == SampleConstants.switchOnValue;

    int pureAudioModeEnableValue =
        (await _readInt(SampleConstants.storageKeyAppConfigPureAudioMode, logSink) ??
            SampleConstants.switchOffValue);
    SampleConstants.pureAudioModeEnabled =
        pureAudioModeEnableValue == SampleConstants.switchOnValue;

    bool bufferingModeConfigured =
        await _readBool(SampleConstants.storageKeyAppConfigBufferingModeConfigured, logSink) ??
            false;
    int bufferingMode = bufferingModeConfigured
        ? await _readInt(SampleConstants.storageKeyAppConfigBufferingMode, logSink) ??
            SampleConstants.bufferingMode
        : SampleConstants.bufferingMode;
    if (bufferingMode < 0 || bufferingMode >= PlayerBufferingMode.values.length) {
      bufferingMode = SampleConstants.bufferingMode;
    }
    int fixedBufferingMs =
        await _readInt(SampleConstants.storageKeyAppConfigFixedBufferingMs, logSink) ??
            SampleConstants.fixedBufferingMs;
    if (fixedBufferingMs <= 0) {
      fixedBufferingMs = SampleConstants.fixedBufferingMs;
    }
    SampleConstants.bufferingMode = bufferingMode;
    SampleConstants.fixedBufferingMs = fixedBufferingMs;
    Player.setDefaultBufferingMode(PlayerBufferingMode.values[bufferingMode],
        bufferingMs: fixedBufferingMs);

    bool clockModeConfigured =
        await _readBool(SampleConstants.storageKeyAppConfigClockModeConfigured, logSink) ?? false;
    int clockMode = clockModeConfigured
        ? await _readInt(SampleConstants.storageKeyAppConfigClockMode, logSink) ??
            SampleConstants.clockMode
        : SampleConstants.clockMode;
    if (clockMode < 0 || clockMode >= PlayerClockMode.values.length) {
      clockMode = SampleConstants.clockMode;
    }
    SampleConstants.clockMode = clockMode;
    if (bufferingMode == PlayerBufferingMode.smooth.index) {
      clockMode = PlayerClockMode.video.index;
      SampleConstants.clockMode = clockMode;
    }
    Player.setDefaultClockMode(PlayerClockMode.values[clockMode]);

    int videoDecoderPreference =
        await _readInt(SampleConstants.storageKeyAppConfigVideoDecoderPreference, logSink) ??
            SampleConstants.videoDecoderPreference;
    videoDecoderPreference = SampleConstants.resolveVideoDecoderPreference(videoDecoderPreference);
    SampleConstants.applyVideoDecoderPreference(videoDecoderPreference);

    int muxMode = SampleConstants.normalizeMuxMode(
        await _readInt(SampleConstants.storageKeyAppConfigMuxMode, logSink) ??
            SampleConstants.switchOffValue);
    final recordVideoCodec =
        await _readInt(SampleConstants.storageKeyAppConfigRecordVideoCodec, logSink) ??
            RecordVideoCodec.source.index;
    SampleConstants.recordVideoCodec =
        recordVideoCodec >= 0 && recordVideoCodec < RecordVideoCodec.values.length
            ? RecordVideoCodec.values[recordVideoCodec]
            : RecordVideoCodec.source;

    prefsStopwatch.stop();
    final sdkStopwatch = Stopwatch()..start();

    final configurations = Configurations(
        id: appId,
        package: packageName,
        httpLogging: httpLoggingEnable,
        debugging: runtimeLoggingEnable,
        environment: environment);
    final initialized = await (initializeKit ?? RapidKit.initialize)(configurations);

    sdkStopwatch.stop();

    if (initialized) {
      (applyMuxMode ?? SampleConstants.applyMuxMode)(muxMode);
      await (setNetworkLogging ?? WifiAbility.set_network_logging_enabled)(true);
    }

    totalStopwatch.stop();
    logSink(
        '[RapidInitialize] stage=init_done initialized=$initialized api_env=${environment.name} prefs_ms=${prefsStopwatch.elapsedMilliseconds} sdk_init_ms=${sdkStopwatch.elapsedMilliseconds} total_ms=${totalStopwatch.elapsedMilliseconds}');
    return initialized;
  }
}
