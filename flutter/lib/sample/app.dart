import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import './rapid_kit_sample.dart';
import 'dart:io' show Platform;
import 'pages/launch/privacy_gate.dart';

void launchSample() {
  _configureSystemUIOverlay();
  runApp(const RapidSampleApp());
}

class RapidSampleApp extends StatelessWidget {
  const RapidSampleApp({
    super.key,
    this.initialDebuggingCode,
    this.initialTargetDeviceId,
    this.initialAccessToken,
    this.skipPrivacyGate = false,
  });

  final String? initialDebuggingCode;
  final String? initialTargetDeviceId;
  final String? initialAccessToken;
  final bool skipPrivacyGate;

  @override
  Widget build(BuildContext context) {
    final splash = SplashPage(
      initialDebuggingCode: initialDebuggingCode,
      initialTargetDeviceId: initialTargetDeviceId,
      initialAccessToken: initialAccessToken,
    );
    return MaterialApp(
      title: 'TG Flutter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
          scaffoldBackgroundColor: SampleThemeConfigure.colorBackground),
      home: skipPrivacyGate
          ? splash
          : PrivacyGate(
              background: const LoginPage(privacy_preview: true),
              builder: (context) => splash,
            ),
      navigatorObservers: [routeObserver, UiHygieneInspector.instance],
      builder: (context, child) {
        return child!;
      },
    );
  }
}

void _configureSystemUIOverlay() {
  if (Platform.isAndroid) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));
  }
}
