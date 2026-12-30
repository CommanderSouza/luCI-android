import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Router;
import 'package:luci_mobile/models/router.dart';
import 'package:luci_mobile/services/api_service.dart';
import 'package:luci_mobile/services/background_monitor.dart';
import 'package:luci_mobile/services/background_worker.dart';
import 'package:luci_mobile/services/interfaces/api_service_interface.dart';
import 'package:luci_mobile/services/secure_storage_service.dart';
import 'package:luci_mobile/utils/logger.dart';

/// Reads how the saved routers are, for ShareWithEscale.kt, which runs this in
/// an engine of its own without a screen.
@pragma('vm:entry-point')
Future<void> shareWithEscale() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  var routers = const <Map<String, Object?>>[];
  try {
    routers = await routersForEscale();
  } catch (e, stack) {
    Logger.exception('Reading the routers for Escale failed', e, stack);
  }
  await const MethodChannel('local.luci/share')
      .invokeMethod<void>('routers', routers);
}

/// What names [router] to Escale: its own id holds the address and the user.
String escaleIdOf(Router router) =>
    sha256.convert(utf8.encode(router.id)).toString().substring(0, 16);

/// The state of every saved router, or nothing after signing out. Only a name
/// and numbers: no password, address, network name or device leaves the app.
Future<List<Map<String, Object?>>> routersForEscale({
  SecureStorageService? storage,
  IApiService Function()? api,
  DateTime Function()? clock,
}) async {
  final store = storage ?? SecureStorageService();
  if (await store.isSignedOut()) return const [];
  final routers = await store.getRouters();
  return Future.wait([
    for (final router in routers)
      _read((api ?? RealApiService.new)(), router, clock ?? DateTime.now),
  ]);
}

Future<Map<String, Object?>> _read(
  IApiService api,
  Router router,
  DateTime Function() clock,
) async {
  final known = {
    'id': escaleIdOf(router),
    'name': router.lastKnownHostname ?? '',
  };
  for (final (address, https) in [
    (router.activeAddress, router.activeUseHttps),
    if (router.hasFallback) (router.inactiveAddress!, router.inactiveUseHttps!),
  ]) {
    try {
      final state = await _state(
        api,
        router,
        address,
        https,
      ).timeout(const Duration(seconds: 8));
      return {
        ...known,
        ...state,
        'reachable': true,
        'time': clock().millisecondsSinceEpoch,
      };
    } catch (e) {
      // Away from home, asleep, or the password changed there: Escale shows
      // the router as out of reach, and opening the app tells which.
      Logger.info('A router did not answer for Escale: ${e.runtimeType}');
    }
  }
  return {...known, 'reachable': false};
}

Future<Map<String, Object?>> _state(
  IApiService api,
  Router router,
  String address,
  bool https,
) async {
  final session = await api.login(
    address,
    router.username,
    router.password,
    https,
  );
  Future<Object?> ask(String object, String method) async {
    try {
      return ubusPayload(
        await api.call(
          address,
          session,
          https,
          object: object,
          method: method,
          params: const {},
        ),
      );
    } catch (_) {
      // Not every account may ask everything; the rest is still worth showing.
      return null;
    }
  }

  final (info, dump, leaseData) = await (
    ask('system', 'info'),
    ask('network.interface', 'dump'),
    ask('luci-rpc', 'getDHCPLeases'),
  ).wait;
  if (info == null && dump == null) {
    throw StateError('The router says nothing about itself');
  }
  final leases = leaseData is Map ? leaseData['dhcp_leases'] : null;
  return {
    if (wanStateFrom(dump) case {'up': final bool up}) 'internet': up,
    if (leases is List) 'clients': clientsFromLeases(leases).length,
    if (info case {'uptime': final num uptime}) 'uptime': uptime.toInt(),
  };
}
