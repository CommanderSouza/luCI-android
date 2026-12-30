class AppConfig {
  static const String githubRepositoryUrl =
      'https://github.com/CommanderSouza/luCI-android';

  // The app this one is a fork of
  static const String upstreamRepositoryUrl =
      'https://github.com/cogwheel0/luci-mobile';

  // GitHub issues URL
  static const String githubIssuesUrl = '$githubRepositoryUrl/issues';

  // Reviewer mode configuration
  static const String reviewerModeKey = 'reviewer_mode_enabled';
  static const String mockDataPath = 'assets/mock/';
  static const Duration reviewerModeActivationDuration = Duration(seconds: 5);
  static const String reviewerModeWatermark = 'Reviewer Mode';
}
