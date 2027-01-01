import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yorker/services/api.client.dart';
import 'package:yorker/theme.dart';

const _date = '2027-03-27T14:00:00.000Z';

Map<String, dynamic> teamJson(String id) =>
    {'id': id, 'name': 'Team $id', 'logo': null};

Map<String, dynamic> playerJson(String teamId, int number, {int credits = 9}) =>
    {
      'id': '$teamId$number',
      'name': 'Player $teamId$number',
      'teamId': teamId,
      'role': 'batsman',
      'credits': credits,
      'photo': null,
      'createdAt': _date,
      'updatedAt': _date,
      'team': teamJson(teamId),
    };

Map<String, dynamic> matchJson({bool isCompleted = false}) => {
      'id': 'm1',
      'name': 'Team A vs Team B',
      'teamAId': 'A',
      'teamBId': 'B',
      'date': _date,
      'status': isCompleted ? 'completed' : 'scheduled',
      'venue': 'Eden Gardens',
      'isCompleted': isCompleted,
      'tournamentId': 't1',
      'teamA': teamJson('A'),
      'teamB': teamJson('B'),
    };

Map<String, dynamic> teamPlayerJson(String teamId, int number,
        {bool isCaptain = false, bool isViceCaptain = false, num points = 0}) =>
    {
      'id': 'utp-$teamId$number',
      'isCaptain': isCaptain,
      'isViceCaptain': isViceCaptain,
      'runs': 5,
      'wickets': 1,
      'points': points,
      'createdAt': _date,
      'updatedAt': _date,
      'player': playerJson(teamId, number),
    };

/// Answers requests from [routes], keyed by e.g. `GET /match/all/t1`.
/// Anything else is a 404. Every request is kept in [requests].
class FakeApi {
  final Map<String, (int, Object)> routes = {};
  final List<http.Request> requests = [];
  Duration delay = Duration.zero;

  late final http.Client client = MockClient((request) async {
    requests.add(request);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final path = request.url.path.replaceFirst('/api/v1', '');
    final (status, body) =
        routes['${request.method} $path'] ?? (404, {'error': 'Not found'});
    return http.Response(jsonEncode(body), status);
  });

  Future<void> pump(WidgetTester tester, Widget screen) {
    return tester.pumpWidget(ProviderScope(
      overrides: [httpClientProvider.overrideWithValue(client)],
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ));
  }
}
