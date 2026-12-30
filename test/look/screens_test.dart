import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luci_mobile/design/escale_theme.dart';
import 'package:luci_mobile/design/icons.dart';
import 'package:luci_mobile/l10n/app_localizations.dart';
import 'package:luci_mobile/l10n/luci_localizations.dart';
import 'package:luci_mobile/main.dart';
import 'package:luci_mobile/models/client.dart';
import 'package:luci_mobile/models/router.dart' as model;
import 'package:luci_mobile/navigation/luci_tab.dart';
import 'package:luci_mobile/screens/addons_screen.dart';
import 'package:luci_mobile/screens/app_preferences_screen.dart';
import 'package:luci_mobile/screens/client_detail_screen.dart';
import 'package:luci_mobile/screens/dashboard_settings_list_screen.dart';
import 'package:luci_mobile/screens/diagnostics_screen.dart';
import 'package:luci_mobile/screens/event_feed_screen.dart';
import 'package:luci_mobile/screens/firewall_screen.dart';
import 'package:luci_mobile/screens/interfaces_screen.dart';
import 'package:luci_mobile/screens/log_screen.dart';
import 'package:luci_mobile/screens/login_screen.dart';
import 'package:luci_mobile/screens/main_screen.dart';
import 'package:luci_mobile/screens/manage_routers_screen.dart';
import 'package:luci_mobile/screens/notifications_screen.dart';
import 'package:luci_mobile/screens/router_dashboard_settings_screen.dart';
import 'package:luci_mobile/screens/services_screen.dart';
import 'package:luci_mobile/screens/splash_screen.dart';
import 'package:luci_mobile/screens/system_settings_screen.dart';
import 'package:luci_mobile/screens/traffic_screen.dart';
import 'package:luci_mobile/screens/wifi_scan_screen.dart';
import 'package:luci_mobile/screens/wireless_screen.dart';
import 'package:luci_mobile/services/mock_api_service.dart';
import 'package:luci_mobile/services/mock_auth_service.dart';
import 'package:luci_mobile/services/mock_glinet_api_service.dart';
import 'package:luci_mobile/services/router_service.dart';
import 'package:luci_mobile/services/throughput_service.dart';
import 'package:luci_mobile/state/app_state.dart';
import 'package:luci_mobile/widgets/platform_ui/platform_ui.dart';
import 'package:material_ui/material_ui.dart' hide Icons;
import 'package:package_info_plus/package_info_plus.dart';

/// Every screen with the sample data of the demo mode. Always checks that it
/// draws, light and dark, at roundness 0 and 24; with `LOOK=directory` it also
/// saves a picture of each. `LOOK_ONLY` is a pattern for the names, and
/// `LOOK_LOCALE` another language:
///
///     LOOK=/tmp/look LOOK_ONLY=dashboard flutter test test/look
void main() {
  final folder = Platform.environment['LOOK'];
  if (folder != null) Directory(folder).createSync(recursive: true);
  final only = Platform.environment['LOOK_ONLY'];

  setUpAll(() async {
    final sdk = File(Platform.resolvedExecutable).parent;
    var fonts = Directory('${sdk.path}/../../material_fonts');
    if (!fonts.existsSync()) {
      fonts = Directory(
        '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts',
      );
    }
    Future<ByteData> read(String name) async =>
        ByteData.sublistView(await File('${fonts.path}/$name').readAsBytes());
    final roboto = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold', 'Black', 'Light']) {
      roboto.addFont(read('Roboto-$weight.ttf'));
    }
    await roboto.load();
    // Material's own widgets still draw a few of its older icons.
    await (FontLoader(
      'MaterialIcons',
    )..addFont(read('MaterialIcons-Regular.otf'))).load();
    final packages = jsonDecode(
      File('.dart_tool/package_config.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final symbols = (packages['packages'] as List).firstWhere(
      (p) => (p as Map)['name'] == 'material_symbols_icons',
    );
    final font = File.fromUri(
      Uri.parse(
        '${(symbols as Map)['rootUri']}/lib/fonts/MaterialSymbolsRounded.ttf',
      ),
    ).readAsBytes().then(ByteData.sublistView);
    await (FontLoader(
      'packages/material_symbols_icons/MaterialSymbolsRounded',
    )..addFont(font)).load();
    PackageInfo.setMockInitialValues(
      appName: 'Router',
      packageName: 'local.luci.android',
      version: '2.0.1',
      buildNumber: '15',
      buildSignature: '',
    );
  });

  for (final (dark, corner) in [
    (false, 24.0),
    (true, 24.0),
    (false, 0.0),
    (true, 0.0),
  ]) {
    for (final screen in _screens.entries) {
      final name = '${screen.key}-${dark ? 'dark' : 'light'}-${corner.round()}';
      if (only != null && !RegExp(only).hasMatch(name)) continue;
      testWidgets(name, (tester) async {
        PlatformUiCapabilities.debugPlatformOverride = TargetPlatform.android;
        addTearDown(PlatformUiCapabilities.resetDebugOverrides);
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.625;
        addTearDown(tester.view.reset);
        // Kept answers belong to the test that read them.
        rootBundle.clear();
        FlutterSecureStorage.setMockInitialValues({});
        EscaleTheme.instance.set(corner: corner, light: _seed, dark: _seed);
        addTearDown(EscaleTheme.instance.set);

        final state = await tester.runAsync(
          screen.value.signedOut ? () async => _app(RouterService()) : _state,
        );
        final boundary = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: boundary,
            child: ProviderScope(
              overrides: [appStateProvider.overrideWith((ref) => state!)],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: EscaleTheme.instance.theme(Brightness.light),
                darkTheme: EscaleTheme.instance.theme(Brightness.dark),
                themeMode: dark ? ThemeMode.dark : ThemeMode.light,
                locale: Locale(Platform.environment['LOOK_LOCALE'] ?? 'en'),
                localizationsDelegates: luciLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Builder(builder: screen.value.screen),
                routes: {'/login': (_) => const LoginScreen()},
              ),
            ),
          ),
        );
        // The splash screen is only the first moments.
        final rounds = screen.key == 'splash' ? 0 : 6;
        for (var i = 0; i < rounds; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 120)),
          );
          await tester.pump(const Duration(milliseconds: 700));
        }
        await screen.value.then?.call(tester);
        if (screen.key == 'splash') {
          await tester.pump(const Duration(milliseconds: 900));
        }
        for (var i = 0; i < rounds ~/ 2; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
        if (folder != null) {
          await tester.runAsync(() async {
            final render =
                boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await render.toImage(pixelRatio: 1.25);
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            await File('$folder/$name.png')
                .writeAsBytes(png!.buffer.asUint8List());
          });
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(minutes: 5));
      });
    }
  }
}

const _seed = {'seed': Color(0xFF6750A4)};

class _Screen {
  const _Screen(this.screen, [this.then]) : signedOut = false;

  /// Without a router yet, and before the first step.
  const _Screen.start(this.screen) : then = null, signedOut = true;

  final WidgetBuilder screen;
  final Future<void> Function(WidgetTester)? then;
  final bool signedOut;
}

Future<void> Function(WidgetTester) _tap(
  List<Finder Function()> finders, {
  int wait = 1,
}) => (tester) async {
  for (final finder in finders) {
    if (finder().evaluate().isEmpty) {
      // Further down a list that is built as it scrolls.
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.ensureVisible(finder().first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(finder().first, warnIfMissed: false);
    for (var i = 0; i < wait; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
    }
  }
};

final _client = Client(
  ipAddress: '192.168.1.100',
  macAddress: 'AA:BB:CC:DD:EE:01',
  hostname: 'living-room-tv',
);

final Map<String, _Screen> _screens = {
  'splash': _Screen.start((_) => const SplashScreen()),
  'login': _Screen.start((_) => const LoginScreen()),
  'dashboard': _Screen((_) => const MainScreen()),
  'network': _Screen((_) => const MainScreen(initialTab: LuciTab.network)),
  'clients': _Screen((_) => const MainScreen(initialTab: LuciTab.clients)),
  'insights': _Screen((_) => const MainScreen(initialTab: LuciTab.insights)),
  'settings': _Screen((_) => const MainScreen(initialTab: LuciTab.settings)),
  'settings-about': _Screen(
    (_) => const MainScreen(initialTab: LuciTab.settings),
    _tap([() => find.text('About')]),
  ),
  'settings-logout': _Screen(
    (_) => const MainScreen(initialTab: LuciTab.settings),
    _tap([() => find.text('Logout')]),
  ),
  'client': _Screen((_) => ClientDetailScreen(client: _client)),
  'interfaces': _Screen((_) => const InterfacesScreen()),
  'interfaces-open': _Screen(
    (_) => const InterfacesScreen(),
    _tap([() => find.text('WAN'), () => find.text('LuCI-WiFi')]),
  ),
  'interfaces-edit': _Screen(
    (_) => const InterfacesScreen(),
    _tap([() => find.text('LuCI-WiFi'), () => find.text('Edit')]),
  ),
  'interfaces-remove': _Screen(
    (_) => const InterfacesScreen(),
    _tap([() => find.text('LuCI-WiFi'), () => find.text('Remove')]),
  ),
  'wireless-edit': _Screen(
    (_) => const WirelessScreen(),
    _tap([() => find.text('LuCI-WiFi')]),
  ),
  'wireless-radio': _Screen(
    (_) => const WirelessScreen(),
    _tap([() => find.byIcon(Icons.tune)]),
  ),
  'wireless': _Screen((_) => const WirelessScreen()),
  'wifi-scan': _Screen((_) => const WifiScanScreen()),
  'wifi-scan-found': _Screen(
    (_) => const WifiScanScreen(),
    _tap([() => find.text('Scan Networks')], wait: 40),
  ),
  'wifi-scan-connect': _Screen((_) => const WifiScanScreen(), (tester) async {
    await _tap([() => find.text('Scan Networks')], wait: 40)(tester);
    await _tap([() => find.byType(ListTile)])(tester);
  }),
  'firewall': _Screen((_) => const FirewallScreen()),
  'firewall-rules': _Screen(
    (_) => const FirewallScreen(),
    _tap([() => find.text('Traffic rules')], wait: 20),
  ),
  'firewall-zones': _Screen(
    (_) => const FirewallScreen(),
    _tap([() => find.text('Zones')], wait: 20),
  ),
  'firewall-add': _Screen(
    (_) => const FirewallScreen(),
    _tap([
      () => find.text('Port forwards'),
      () => find.byType(FloatingActionButton),
    ], wait: 20),
  ),
  'addons': _Screen((_) => const AddonsScreen()),
  'addon-sqm': _Screen(
    (_) => const AddonsScreen(),
    _tap([() => find.text('SQM / QoS')]),
  ),
  'services': _Screen((_) => const ServicesScreen()),
  'services-menu': _Screen(
    (_) => const ServicesScreen(),
    _tap([() => find.byIcon(Icons.more_vert)]),
  ),
  'system': _Screen((_) => const SystemSettingsScreen()),
  'system-zone': _Screen(
    (_) => const SystemSettingsScreen(),
    _tap([
      () => find.text('System'),
      () => find.byIcon(Icons.schedule),
    ], wait: 20),
  ),
  'traffic': _Screen((_) => const TrafficScreen()),
  'log': _Screen((_) => const LogScreen()),
  'events': _Screen((_) => const EventFeedScreen()),
  'diagnostics': _Screen((_) => const DiagnosticsScreen()),
  'routers': _Screen((_) => const ManageRoutersScreen()),
  'routers-add': _Screen(
    (_) => const ManageRoutersScreen(),
    _tap([() => find.text('Add Router')]),
  ),
  'routers-remove': _Screen(
    (_) => const ManageRoutersScreen(),
    _tap([() => find.byIcon(Icons.delete_outline)]),
  ),
  'preferences': _Screen((_) => const AppPreferencesScreen()),
  'notifications': _Screen((_) => const NotificationsScreen()),
  'dashboard-list': _Screen((_) => const DashboardSettingsListScreen()),
  'dashboard-settings': _Screen(
    (_) => const RouterDashboardSettingsScreen(routerId: 'home'),
  ),
  'dashboard-settings-some': _Screen(
    (_) => const RouterDashboardSettingsScreen(routerId: 'home'),
    _tap([() => find.byType(Switch), () => find.byType(Switch).at(1)]),
  ),
  'dashboard-router': _Screen(
    (_) => const MainScreen(),
    _tap([() => find.text('LuCI-Router')]),
  ),
  'clients-open': _Screen(
    (_) => const MainScreen(initialTab: LuciTab.clients),
    _tap([() => find.byTooltip('Expand details')]),
  ),
};

Future<AppState> _state() async {
  final routers = RouterService();
  for (final (id, address, name) in [
    ('home', '192.168.1.1', 'OpenWrt'),
    ('upstairs', '192.168.1.2', 'upstairs'),
  ]) {
    await routers.addRouter(
      model.Router(
        id: id,
        ipAddress: address,
        username: 'root',
        password: 'password',
        useHttps: false,
        lastKnownHostname: name,
      ),
    );
  }
  final state = _app(routers);
  await state.fetchDashboardData();
  return state;
}

AppState _app(RouterService routers) => _Demo(routers);

/// The demo mode's answers, with saved routers and without its watermark.
class _Demo extends AppState {
  _Demo(RouterService routers)
    : super.forTesting(
        apiService: MockApiService(),
        authService: MockAuthService(),
        glInetApiService: MockGlInetApiService(),
        routerService: routers,
        throughputService: ThroughputService(),
      );

  @override
  Future<List<Client>> fetchAggregatedClients() async => [
    _client,
    Client(
      ipAddress: '192.168.1.102',
      macAddress: 'AA:BB:CC:DD:EE:02',
      hostname: 'phone',
      vendor: 'Nothing',
      connectionType: ConnectionType.wireless,
      leaseTime: 40000,
    ),
    Client(
      ipAddress: '192.168.1.103',
      macAddress: 'AA:BB:CC:DD:EE:03',
      hostname: 'printer',
      connectionType: ConnectionType.wired,
      isOnline: false,
    ),
  ];
}
