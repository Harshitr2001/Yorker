import 'package:yorker/models/team_selection.dart';
import 'package:yorker/models/user_team.dart';
import 'package:yorker/services/api.client.dart';

class UserTeamRepository {
  final ApiClient _api;

  UserTeamRepository(this._api);

  Future<List<UserTeam>> fetchUserTeams(String matchId) async {
    final List<dynamic> data = await _api.get('/user-team/match/$matchId');
    return data.map((json) => UserTeam.fromJson(json)).toList();
  }

  Future<UserTeam> fetchTeam(String teamId) async {
    return UserTeam.fromJson(await _api.get('/user-team/players/$teamId'));
  }

  Future<void> createTeam(String matchId, TeamSelection selection) async {
    await _api.post('/user-team/create/$matchId', {
      'players': selection.playerIds,
      'captainId': selection.captainId,
      'viceCaptainId': selection.viceCaptainId,
    });
  }
}
