import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luci_mobile/l10n/app_localizations.dart';
import 'package:luci_mobile/l10n/luci_localizations.dart';
import 'package:luci_mobile/models/router.dart' as model;
import 'package:luci_mobile/screens/clients_screen.dart';
import 'package:luci_mobile/screens/main_screen.dart';
import 'package:luci_mobile/services/mock_api_service.dart';
import 'package:luci_mobile/services/mock_auth_service.dart';
import 'package:luci_mobile/services/mock_glinet_api_service.dart';
import 'package:luci_mobile/services/router_service.dart';
import 'package:luci_mobile/services/share_with_escale.dart';
import 'package:luci_mobile/services/throughput_service.dart';
import 'package:luci_mobile/state/app_state.dart';
import 'package:luci_mobile/state/app_state_provider.dart';
import 'package:luci_mobile/widgets/platform_ui/platform_ui.dart';
import 'package:material_ui/material_ui.dart';

class _Auth extends MockAuthService {
  _Auth(this.signedIn);
  final bool signedIn;

  @override
  bool get isAuthenticated => signedIn;
}

class _App extends AppState {
  _App(RouterService routers, {required bool signedIn})
    : super.forTesting(
        apiService: MockApiService(),
        authService: _Auth(signedIn),
        glInetApiService: MockGlInetApiService(),
        routerService: routers,
        throughputService: ThroughputService(),
      );

  String? selected;

  @override
  Future<void> selectRouter(String id, {BuildContext? context}) async =>
      selected = id;
}

final _routers = [
  for (final id in ['downstairs', 'upstairs'])
    model.Router(
      id: id,
      ipAddress: '192.168.1.1',
      username: 'root',
      password: 'password',
      useHttps: false,
    ),
];

void main() {
  /// What waits in MainActivity.kt.
  Map<String, String>? waiting;

  Future<_App> open(WidgetTester tester, {bool signedIn = true}) async {
    PlatformUiCapabilities.debugPlatformOverride = TargetPlatform.android;
    addTearDown(PlatformUiCapabilities.resetDebugOverrides);
    FlutterSecureStorage.setMockInitialValues({});
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('local.luci/launch'),
      (call) async {
        final request = waiting;
        waiting = null;
        return request;
      },
    );
    final routers = RouterService();
    for (final router in _routers) {
      await routers.addRouter(router);
    }
    final state = _App(routers, signedIn: signedIn);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appStateProvider.overrideWith((ref) => state)],
        child: const MaterialApp(
          localizationsDelegates: luciLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MainScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    return state;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5));
  }

  testWidgets('a search opens the clients on it', (tester) async {
    waiting = {'search': 'printer'};
    await open(tester);
    final clients = tester.widget<ClientsScreen>(find.byType(ClientsScreen));
    expect(clients.initialSearch, 'printer');
    await close(tester);
  });

  testWidgets('a router is opened by the id that Escale has', (tester) async {
    waiting = {'router': escaleIdOf(_routers.last)};
    final state = await open(tester);
    expect(state.selected, 'upstairs');
    await close(tester);
  });

  testWidgets('it waits until somebody is signed in', (tester) async {
    waiting = {'search': 'printer'};
    await open(tester, signedIn: false);
    expect(waiting, isNotNull);
    expect(find.byType(ClientsScreen), findsNothing);
    await close(tester);
  });
}
