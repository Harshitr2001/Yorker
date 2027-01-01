import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yorker/repository/auth.local.repository.dart';
import 'package:yorker/screens/create_team.dart';
import 'package:yorker/screens/login.dart';
import 'package:yorker/screens/match_leader_board.dart';
import 'package:yorker/screens/match_user_teams.dart';
import 'package:yorker/screens/matches.dart';
import 'package:yorker/screens/public_user_team_detail.dart';
import 'package:yorker/screens/splash.dart';
import 'fake_api.dart';

void main() {
  late FakeApi api;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    api = FakeApi();
  });

  group('login', () {
    Future<void> submit(WidgetTester tester) async {
      await tester.enterText(find.byType(TextFormField).first, 'akipiD');
      await tester.enterText(find.byType(TextFormField).last, '123456');
      await tester.tap(find.text("Let's play"));
      await tester.pumpAndSettle();
    }

    testWidgets('keeps what was typed when the password is wrong',
        (tester) async {
      api.routes['POST /user/login'] =
          (401, {'error': 'Invalid username or password'});
      await api.pump(tester, const LoginPage());
      await submit(tester);

      expect(find.text('Invalid username or password'), findsOneWidget);
      expect(find.text('akipiD'), findsOneWidget);
    });

    testWidgets('stores the token and opens tournaments', (tester) async {
      api.routes['POST /user/login'] = (200, {'accessToken': 'abc'});
      api.routes['GET /tournament/all'] = (200, []);
      await api.pump(tester, const LoginPage());
      await submit(tester);

      expect(find.text('No tournaments right now'), findsOneWidget);
      expect(api.requests.last.headers['Authorization'], 'Bearer abc');
    });

    testWidgets('validates before sending anything', (tester) async {
      await api.pump(tester, const LoginPage());
      await tester.tap(find.text("Let's play"));
      await tester.pumpAndSettle();

      expect(find.text('Enter your username'), findsOneWidget);
      expect(find.text('Use at least 6 characters'), findsOneWidget);
      expect(api.requests, isEmpty);
    });
  });

  group('splash', () {
    testWidgets('a server error offers a retry and keeps the session',
        (tester) async {
      SharedPreferences.setMockInitialValues({'accessToken': 'abc'});
      api.routes['GET /user/me'] = (500, {'error': 'Server is down'});
      await api.pump(tester, const SplashScreen());
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Server is down'), findsOneWidget);
      expect(await LocalStorage.getToken(), 'abc');

      api.routes['GET /user/me'] = (200, {'currentUser': {}});
      api.routes['GET /tournament/all'] = (200, []);
      await tester.tap(find.text('Try again'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Tournaments'), findsOneWidget);
    });

    testWidgets('an expired session goes to login', (tester) async {
      SharedPreferences.setMockInitialValues({'accessToken': 'old'});
      api.routes['GET /user/me'] = (401, {'error': 'Invalid token'});
      await api.pump(tester, const SplashScreen());
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.byType(LoginPage), findsOneWidget);
      expect(await LocalStorage.getToken(), isNull);
    });
  });

  group('create team', () {
    setUp(() {
      api.routes['GET /match/all-players/m1'] = (
        200,
        {
          ...matchJson(),
          'players': [
            for (final team in ['A', 'B'])
              for (var i = 1; i <= 8; i++) playerJson(team, i),
          ],
        }
      );
    });

    Future<void> tapVisible(WidgetTester tester, Finder finder) async {
      await tester.scrollUntilVisible(finder, 80,
          scrollable: find
              .descendant(
                  of: find.byType(ListView).hitTestable(),
                  matching: find.byType(Scrollable))
              .first);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    testWidgets('picks, saves and lands on my teams', (tester) async {
      tester.view.physicalSize = const Size(400, 850);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      api.routes['GET /match/all/t1'] = (200, [matchJson()]);
      api.routes['POST /user-team/create/m1'] = (201, {'message': 'ok'});
      api.routes['GET /user-team/match/m1'] = (200, []);
      await api.pump(tester,
          const MatchListScreen(tournamentId: 't1', tournamentName: 'IPL'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create team'));
      await tester.pumpAndSettle();

      for (var i = 1; i <= 6; i++) {
        await tapVisible(tester, find.byTooltip('Add Player A$i'));
      }
      await tester.tap(find.text('Team B'));
      await tester.pumpAndSettle();
      for (var i = 1; i <= 5; i++) {
        await tapVisible(tester, find.byTooltip('Add Player B$i'));
      }
      expect(find.text('11/11'), findsOneWidget);
      expect(find.text('Choose a captain (C)'), findsOneWidget);

      await tester.tap(find.text('C').hitTestable().first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('VC').hitTestable().last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save team'));
      await tester.pumpAndSettle();

      final request = api.requests.firstWhere((r) => r.method == 'POST');
      final body = jsonDecode(request.body);
      expect(body['players'], hasLength(11));
      expect(body['players'], contains(body['captainId']));
      expect(body['captainId'], isNot(body['viceCaptainId']));
      expect(find.byType(UserTeamsListPage), findsOneWidget);
    });

    testWidgets('asks before throwing picks away', (tester) async {
      await api.pump(tester, const CreateTeam(matchId: 'm1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add Player A1'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard this team?'), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('1/11'), findsOneWidget);
    });

    testWidgets('a failed load can be retried', (tester) async {
      final squads = api.routes.remove('GET /match/all-players/m1')!;
      await api.pump(tester, const CreateTeam(matchId: 'm1'));
      await tester.pumpAndSettle();
      expect(find.text("That didn't load"), findsOneWidget);

      api.routes['GET /match/all-players/m1'] = squads;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('0/11'), findsOneWidget);
    });
  });

  testWidgets('a slow server is explained, then the hint goes away',
      (tester) async {
    api.routes['GET /match/all/t1'] = (200, [matchJson()]);
    api.delay = const Duration(seconds: 40);
    await api.pump(tester,
        const MatchListScreen(tournamentId: 't1', tournamentName: 'IPL'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('Waking up'), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    expect(find.textContaining('Waking up'), findsOneWidget);

    await tester.pump(const Duration(seconds: 40));
    await tester.pumpAndSettle();
    expect(find.textContaining('Waking up'), findsNothing);
    expect(find.text('Create team'), findsOneWidget);
  });

  testWidgets('completed matches have their own tab', (tester) async {
    api.routes['GET /match/all/t1'] =
        (200, [matchJson(), matchJson(isCompleted: true)]);
    await api.pump(tester,
        const MatchListScreen(tournamentId: 't1', tournamentName: 'IPL'));
    await tester.pumpAndSettle();
    expect(find.text('Create team'), findsOneWidget);
    expect(find.text('Leaderboard'), findsNothing);

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();
    expect(find.text('Create team'), findsNothing);
    expect(find.text('Leaderboard'), findsOneWidget);
  });

  group('results', () {
    final scoredTeam = {
      'id': 'ut1',
      'match': matchJson(isCompleted: true),
      'captain': teamPlayerJson('A', 1, isCaptain: true, points: 30),
      'viceCaptain': teamPlayerJson('B', 1, isViceCaptain: true, points: 22.5),
      'isScoredComputed': true,
      'pointsObtained': 474.5,
      'leaderBoardRank': 1,
    };

    testWidgets('half points are shown on my teams', (tester) async {
      api.routes['GET /user-team/match/m1'] = (200, [scoredTeam]);
      await api.pump(
          tester, const UserTeamsListPage(matchId: 'm1', isCompleted: true));
      await tester.pumpAndSettle();
      expect(find.text('#1 · 474.5 pts'), findsOneWidget);
      expect(find.text('New team'), findsNothing);
    });

    testWidgets('team details explain the points', (tester) async {
      api.routes['GET /user-team/players/ut1'] = (
        200,
        {
          ...scoredTeam,
          'players': [scoredTeam['viceCaptain'], scoredTeam['captain']],
        }
      );
      await api.pump(tester, const PublicTeamDetailsPage(teamId: 'ut1'));
      await tester.pumpAndSettle();
      expect(find.text('474.5'), findsOneWidget);
      expect(find.text('22.5 pts'), findsOneWidget);
      expect(find.text('5 runs · 1 wicket'), findsNWidgets(2));
    });

    testWidgets('tied users share a rank', (tester) async {
      api.routes['GET /match/leader-board/m1'] = (
        200,
        [
          for (final (name, points) in [('ann', 50), ('ben', 50), ('cat', 10)])
            {'teamId': name, 'userName': name, 'totalPoints': points},
        ]
      );
      await api.pump(tester, const MatchLeaderBoard(matchId: 'm1'));
      await tester.pumpAndSettle();
      expect(find.text('1'), findsNWidgets(2));
      expect(find.text('3'), findsOneWidget);
    });
  });

  testWidgets('screens fit a small phone with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    api.routes['GET /match/all/t1'] =
        (200, [matchJson(), matchJson(isCompleted: true)]);
    await api.pump(tester,
        const MatchListScreen(tournamentId: 't1', tournamentName: 'IPL 2027'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    api.routes['GET /match/all-players/m1'] = (
      200,
      {
        ...matchJson(),
        'players': [playerJson('A', 1), playerJson('B', 1)],
      }
    );
    await tester.tap(find.text('Create team').hitTestable().first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add Player A1'));
    await tester.pumpAndSettle();
    expect(find.text('1/11'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
