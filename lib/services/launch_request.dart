import 'package:flutter/services.dart';

/// What the launcher opened the app for: a [router], by the id that
/// share_with_escale.dart gave it, or a [search] among the clients.
typedef LaunchRequest = ({String? router, String? search});

/// Asks MainActivity.kt what the app was opened for.
abstract final class LaunchRequests {
  static const _channel = MethodChannel('local.luci/launch');

  /// Calls [show] with what waits now, and again when something comes.
  static void listen(void Function(LaunchRequest) show) {
    Future<void> take() async {
      try {
        final waiting = await _channel.invokeMapMethod<String, String>('take');
        if (waiting == null) return;
        show((router: waiting['router'], search: waiting['search']));
      } on MissingPluginException {
        // Not on Android.
      }
    }

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'asked') await take();
    });
    take();
  }

  static void stop() => _channel.setMethodCallHandler(null);
}
