import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../configure/rapid_kit_sample_configure.dart';
import '../../widgets/rapid_kit_sample_widget.dart';

const String rapidAppVersionDefine = String.fromEnvironment(
  'RAPID_APP_VERSION',
  defaultValue: '1.0.0',
);
const String rapidAppBuildNumberDefine = String.fromEnvironment(
  'RAPID_APP_BUILD_NUMBER',
  defaultValue: '1',
);
const String rapidGitCommitDefine = String.fromEnvironment(
  'RAPID_GIT_COMMIT',
  defaultValue: '',
);

class HomeBuildInfo {
  const HomeBuildInfo({
    required this.version,
    required this.buildNumber,
    required this.gitCommit,
  });

  factory HomeBuildInfo.fromEnvironment() {
    return const HomeBuildInfo(
      version: rapidAppVersionDefine,
      buildNumber: rapidAppBuildNumberDefine,
      gitCommit: rapidGitCommitDefine,
    );
  }

  final String version;
  final String buildNumber;
  final String gitCommit;

  String get normalizedVersion {
    final trimmed = version.trim();
    return trimmed.isEmpty ? '1.0.0' : trimmed;
  }

  String get normalizedBuildNumber {
    final trimmed = buildNumber.trim();
    return trimmed.isEmpty ? '1' : trimmed;
  }

  String get fullCommit => gitCommit.trim();

  bool get hasCommit => fullCommit.isNotEmpty;

  String get shortCommit {
    if (!hasCommit) return 'local';
    return fullCommit.length > 8 ? fullCommit.substring(0, 8) : fullCommit;
  }

  String get summaryLabel =>
      'v$normalizedVersion (Build $normalizedBuildNumber) · $shortCommit';
}

class HomeBuildInfoBar extends StatelessWidget {
  const HomeBuildInfoBar({super.key, this.info});

  final HomeBuildInfo? info;

  @override
  Widget build(BuildContext context) {
    final resolved = info ?? HomeBuildInfo.fromEnvironment();
    return Material(
      color: SampleThemeConfigure.colorForeground,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: const ValueKey('rapid-home-build-info-bar'),
        borderRadius: BorderRadius.circular(10),
        onTap: () => _showDetailDialog(context, resolved),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: const Color(0x40659287),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: SampleThemeConfigure.colorPrimary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  resolved.summaryLabel,
                  key: const ValueKey('rapid-home-build-info-text'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: SampleThemeConfigure.colorTextPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (resolved.hasCommit) ...[
                const SizedBox(width: 6),
                InkWell(
                  key: const ValueKey('rapid-home-build-info-copy-action'),
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => _copyFullCommit(context, resolved),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 16,
                      color: SampleThemeConfigure.colorPrimary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _copyFullCommit(BuildContext context, HomeBuildInfo data) async {
    if (!data.hasCommit) return;
    await Clipboard.setData(ClipboardData(text: data.fullCommit));
    if (!context.mounted) return;
    SnackTips.show(context, '已复制完整 Commit: ${data.shortCommit}');
  }

  Future<void> _showDetailDialog(BuildContext context, HomeBuildInfo data) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          key: const ValueKey('rapid-home-build-info-dialog'),
          title: const Text('版本与构建信息'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('版本号：v${data.normalizedVersion}'),
                const SizedBox(height: 6),
                Text('Build 号：${data.normalizedBuildNumber}'),
                const SizedBox(height: 6),
                const Text('代码 Commit：'),
                const SizedBox(height: 4),
                SelectableText(
                  data.hasCommit ? data.fullCommit : 'local',
                  key: const ValueKey('rapid-home-build-info-full-commit'),
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            if (data.hasCommit)
              TextButton(
                key: const ValueKey('rapid-home-build-info-dialog-copy'),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: data.fullCommit));
                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();
                  if (!context.mounted) return;
                  SnackTips.show(context, '已复制完整 Commit: ${data.shortCommit}');
                },
                child: const Text('复制完整 SHA'),
              ),
            TextButton(
              key: const ValueKey('rapid-home-build-info-dialog-close'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('关闭'),
            ),
          ],
        );
      },
    );
  }
}
