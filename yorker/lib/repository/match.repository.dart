import 'package:yorker/models/leaderboard_entry.dart';
import 'package:yorker/models/match.dart';
import 'package:yorker/services/api.client.dart';

class MatchRepository {
  final ApiClient _api;

  MatchRepository(this._api);

  Future<List<Match>> fetchMatches(String tournamentId) async {
    final List<dynamic> data = await _api.get('/match/all/$tournamentId');
    return data.map((json) => Match.fromJson(json)).toList();
  }

  Future<Match> fetchMatchWithPlayers(String matchId) async {
    return Match.fromJson(await _api.get('/match/all-players/$matchId'));
  }

  Future<List<LeaderboardEntry>> fetchLeaderboard(String matchId) async {
    final List<dynamic> data = await _api.get('/match/leader-board/$matchId');
    return data.map((json) => LeaderboardEntry.fromJson(json)).toList();
  }
}
