import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/models/leaderboard_entry.dart';
import 'package:yorker/models/match.dart';
import 'package:yorker/repository/match.repository.dart';
import 'package:yorker/services/api.client.dart';

final matchRepositoryProvider =
    Provider((ref) => MatchRepository(ref.watch(apiClientProvider)));

/// The matches of a tournament.
final matchesProvider = FutureProvider.autoDispose.family<List<Match>, String>(
    (ref, tournamentId) =>
        ref.watch(matchRepositoryProvider).fetchMatches(tournamentId));

/// One match, including the squads of both teams.
final matchWithPlayersProvider = FutureProvider.autoDispose
    .family<Match, String>((ref, matchId) =>
        ref.watch(matchRepositoryProvider).fetchMatchWithPlayers(matchId));

final leaderboardProvider = FutureProvider.autoDispose
    .family<List<LeaderboardEntry>, String>((ref, matchId) =>
        ref.watch(matchRepositoryProvider).fetchLeaderboard(matchId));
