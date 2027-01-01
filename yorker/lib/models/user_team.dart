import 'package:yorker/models/match.dart';
import 'package:yorker/models/user_team_player.dart';

class UserTeam {
  final String id;
  final Match match;
  final UserTeamPlayer? viceCaptain;
  final UserTeamPlayer? captain;
  final bool? isScoredComputed;
  final num? pointsObtained;
  final num? leaderBoardRank;
  final List<UserTeamPlayer>? players;

  const UserTeam(
      {required this.id,
      required this.match,
      required this.viceCaptain,
      required this.captain,
      this.isScoredComputed,
      this.pointsObtained,
      required this.players,
      this.leaderBoardRank});

  factory UserTeam.fromJson(Map<String, dynamic> map) {
    return UserTeam(
      id: map['id'] as String,
      match: Match.fromJson(map['match'] as Map<String, dynamic>),
      viceCaptain: map['viceCaptain'] != null
          ? UserTeamPlayer.fromJson(map['viceCaptain'] as Map<String, dynamic>)
          : null,
      captain: map['captain'] != null
          ? UserTeamPlayer.fromJson(map['captain'] as Map<String, dynamic>)
          : null,
      isScoredComputed: map['isScoredComputed'] as bool?,
      leaderBoardRank: map['leaderBoardRank'] as num?,
      pointsObtained: map['pointsObtained'] as num?,
      players: map['players'] != null
          ? (map['players'] as List)
              .map((playerJson) => UserTeamPlayer.fromJson(playerJson))
              .toList()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'match': match.toJson(),
      'viceCaptain': viceCaptain?.toJson(),
      'captain': captain?.toJson(),
      'isScoredComputed': isScoredComputed,
      'pointsObtained': pointsObtained,
      'leaderBoardRank': leaderBoardRank,
      'players': players?.map((player) => player.toJson()).toList(),
    };
  }
}
