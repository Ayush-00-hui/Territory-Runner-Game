/// Evaluates Play Store minimum supported build version returned by GET /v1/config.
class AppVersionConfig {
  final int minSupportedBuild;
  final String latestVersion;
  final String playStoreUrl;

  const AppVersionConfig({
    required this.minSupportedBuild,
    required this.latestVersion,
    required this.playStoreUrl,
  });

  factory AppVersionConfig.fromJson(Map<String, dynamic> json) {
    return AppVersionConfig(
      minSupportedBuild: (json['min_supported_build'] as num?)?.toInt() ?? 1,
      latestVersion: (json['latest_version'] as String?) ?? '1.0.0',
      playStoreUrl: (json['play_store_url'] as String?) ?? 'https://play.google.com/store/apps/details?id=com.territoryrunner.app',
    );
  }

  bool isUpdateRequired(int currentBuildNumber) =>
      currentBuildNumber < minSupportedBuild;
}
