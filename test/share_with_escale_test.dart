import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luci_mobile/models/router.dart';
import 'package:luci_mobile/services/mock_api_service.dart';
import 'package:luci_mobile/services/secure_storage_service.dart';
import 'package:luci_mobile/services/share_with_escale.dart';
import 'package:material_ui/material_ui.dart' hide Router;

/// The demo mode's router, answering at [reachable] only.
class _Api extends MockApiService {
  _Api(this.reachable);

  final Set<String> reachable;
  final asked = <String>[];

  @override
  Future<String> login(
    String ipAddress,
    String username,
    String password,
    bool useHttps, {
    BuildContext? context,
  }) async {
    if (!reachable.contains(ipAddress)) throw Exception('No route to host');
    return 'session';
  }

  @override
  Future<dynamic> call(
    String ipAddress,
    String sysauth,
    bool useHttps, {
    required String object,
    required String method,
    Map<String, dynamic>? params,
    BuildContext? context,
  }) async {
    asked.add('$object.$method');
    return switch ('$object.$method') {
      'system.info' => [
        0,
        {'uptime': 93784},
      ],
      'network.interface.dump' => [
        0,
        {
          'interface': [
            {'interface': 'lan', 'up': true},
            {'interface': 'wan', 'up': true},
          ],
        },
      ],
      'luci-rpc.getDHCPLeases' => [
        0,
        {
          'dhcp_leases': [
            {
              'ipaddr': '192.168.1.20',
              'macaddr': 'AA:BB:CC:00:00:01',
              'hostname': 'secret-phone',
            },
          ],
        },
      ],
      _ => throw StateError('$object.$method is not for Escale'),
    };
  }
}

Router _router(String address, {String? name, String? fallback}) => Router(
  id: '$address-root',
  ipAddress: address,
  username: 'root',
  password: 'hunter2',
  useHttps: false,
  lastKnownHostname: name,
  alternateAddress: fallback,
  alternateUseHttps: fallback == null ? null : true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SecureStorageService storage;
  final now = DateTime(2026, 12, 30);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    storage = SecureStorageService();
  });

  Future<List<Map<String, Object?>>> read(_Api api) =>
      routersForEscale(storage: storage, api: () => api, clock: () => now);

  test('a router says how it is, and nothing else leaves the app', () async {
    await storage.saveRouters([_router('192.168.1.1', name: 'Home')]);
    final routers = await read(_Api({'192.168.1.1'}));

    expect(routers.single, {
      'id': escaleIdOf(_router('192.168.1.1')),
      'name': 'Home',
      'reachable': true,
      'internet': true,
      'clients': 1,
      'uptime': 93784,
      'time': now.millisecondsSinceEpoch,
    });
    final text = jsonEncode(routers);
    for (final secret in ['192.168', 'hunter2', 'root', 'phone', 'AA:BB']) {
      expect(text, isNot(contains(secret)));
    }
  });

  test('the second address counts where the first does not answer', () async {
    await storage.saveRouters([
      _router('192.168.1.1', name: 'Home', fallback: 'router.example.org'),
      _router('192.168.1.2'),
    ]);
    final routers = await read(_Api({'router.example.org'}));

    expect([for (final r in routers) r['reachable']], [true, false]);
    // Nothing is made up about the one out of reach.
    expect(routers.last.keys, ['id', 'name', 'reachable']);
  });

  test('nothing after signing out', () async {
    await storage.saveRouters([_router('192.168.1.1', name: 'Home')]);
    await storage.setSignedOut(true);
    final api = _Api({'192.168.1.1'});
    expect(await read(api), isEmpty);
    expect(api.asked, isEmpty);
  });
}
