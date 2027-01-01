import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/models/user_team.dart';
import 'package:yorker/repository/user.team.repository.dart';
import 'package:yorker/services/api.client.dart';

final userTeamRepositoryProvider =
    Provider((ref) => UserTeamRepository(ref.watch(apiClientProvider)));

/// The logged-in user's teams for a match.
final userTeamsProvider = FutureProvider.autoDispose
    .family<List<UserTeam>, String>((ref, matchId) =>
        ref.watch(userTeamRepositoryProvider).fetchUserTeams(matchId));

/// Any user's team, including its players.
final teamDetailsProvider = FutureProvider.autoDispose.family<UserTeam, String>(
    (ref, teamId) => ref.watch(userTeamRepositoryProvider).fetchTeam(teamId));
