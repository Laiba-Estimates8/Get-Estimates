import 'dart:convert';

import 'package:app/core/logging/homeowner_logger.dart';
import 'package:app/core/logging/route_logging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late HomeownerRouteLoggingCoordinator coordinator;
  late List<Map<String, dynamic>> payloads;

  setUp(() {
    coordinator = HomeownerRouteLoggingCoordinator.forTest();
    coordinator.debugResetState();
    HomeownerLogger.clearTrace();
    payloads = <Map<String, dynamic>>[];
    HomeownerLogger.testListener = (line) {
      payloads.add(_decodePayload(line));
    };
  });

  tearDown(() {
    HomeownerLogger.testListener = null;
    HomeownerLogger.clearTrace();
  });

  test('logs navigation start and completion with same trace id', () {
    final state = coordinator.startRoute(
      const RouteSettings(
        name: '/role/home-owner/projects/bids',
        arguments: <String, Object?>{'traceId': 'trace-route-1'},
      ),
    );

    coordinator.completeRoute(state);

    expect(payloads, hasLength(2));
    expect(payloads[0]['event'], 'route_navigate_start');
    expect(payloads[1]['event'], 'route_navigate_complete');

    final startMetadata = _metadataAt(payloads, 0);
    final completeMetadata = _metadataAt(payloads, 1);
    expect(startMetadata['traceId'], 'trace-route-1');
    expect(completeMetadata['traceId'], 'trace-route-1');
    expect(startMetadata['feature'], 'projects');
    expect(completeMetadata['toRoute'], '/role/home-owner/projects/bids');
  });

  test('logs route pop for logged routes', () {
    final state = coordinator.startRoute(
      const RouteSettings(
        name: '/role/home-owner/help/live-chat',
        arguments: <String, Object?>{'traceId': 'trace-route-2'},
      ),
    );
    final currentRoute = HomeownerLoggedPageRoute<void>(
      logState: state,
      coordinator: coordinator,
      child: const SizedBox.shrink(),
      settings: const RouteSettings(name: '/role/home-owner/help/live-chat'),
      transitionDuration: Duration.zero,
    );
    final previousRoute = MaterialPageRoute<void>(
      settings: const RouteSettings(name: '/role/home-owner/help'),
      builder: (_) => const SizedBox.shrink(),
    );

    coordinator.onPop(currentRoute, previousRoute);

    expect(payloads.last['event'], 'route_pop');
    final metadata = _metadataAt(payloads, payloads.length - 1);
    expect(metadata['fromRoute'], '/role/home-owner/help/live-chat');
    expect(metadata['toRoute'], '/role/home-owner/help');
    expect(metadata['traceId'], 'trace-route-2');
  });

  test('logs blocked protected-route attempts', () {
    coordinator.logBlockedRoute(
      routeName: '/role/home-owner/profile/edit',
      fallbackRouteName: '/role/home-owner',
      arguments: const <String, Object?>{'traceId': 'trace-route-3'},
      message: 'Enter your phone number to continue.',
    );

    expect(payloads.single['event'], 'route_blocked');
    final metadata = _metadataAt(payloads, 0);
    expect(metadata['feature'], 'profile');
    expect(metadata['traceId'], 'trace-route-3');
    expect(metadata['toRoute'], '/role/home-owner');
  });
}

Map<String, dynamic> _decodePayload(String line) {
  const prefix = '[HomeownerLog] ';
  final encoded = line.startsWith(prefix)
      ? line.substring(prefix.length)
      : line;
  return jsonDecode(encoded) as Map<String, dynamic>;
}

Map<String, dynamic> _metadataAt(
  List<Map<String, dynamic>> payloads,
  int index,
) {
  return Map<String, dynamic>.from(payloads[index]['metadata'] as Map);
}
