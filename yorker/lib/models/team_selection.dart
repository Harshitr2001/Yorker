import 'package:yorker/models/player.dart';

/// The fantasy team being built, and the rules it has to follow.
///
/// Credits and counts are derived from the picked players, so they can never
/// drift out of step with the selection.
class TeamSelection {
  static const int teamSize = 11;
  static const int maxPerTeam = 7;
  static const int totalCredits = 100;

  final Map<String, Player> _players = {};
  String? _captainId;
  String? _viceCaptainId;

  String? get captainId => _captainId;
  String? get viceCaptainId => _viceCaptainId;
  List<String> get playerIds => _players.keys.toList();
  int get count => _players.length;
  bool get isEmpty => _players.isEmpty;
  int get creditsLeft =>
      totalCredits - _players.values.fold(0, (sum, p) => sum + p.credits);

  bool contains(Player player) => _players.containsKey(player.id);

  int countFrom(String teamId) =>
      _players.values.where((player) => player.teamId == teamId).length;

  /// Why [player] cannot be added right now, or null if they can.
  String? blockReason(Player player) {
    if (count >= teamSize) {
      return 'You already have $teamSize players. Remove one to swap.';
    }
    if (countFrom(player.teamId) >= maxPerTeam) {
      return 'You can pick at most $maxPerTeam players from ${player.team.name}.';
    }
    if (player.credits > creditsLeft) {
      return '${player.name} costs ${player.credits} credits and you have $creditsLeft left.';
    }
    return null;
  }

  /// Adds [player] if the rules allow it. Returns the reason when they don't.
  String? add(Player player) {
    final reason = blockReason(player);
    if (reason == null) _players[player.id] = player;
    return reason;
  }

  void remove(Player player) {
    _players.remove(player.id);
    if (_captainId == player.id) _captainId = null;
    if (_viceCaptainId == player.id) _viceCaptainId = null;
  }

  void toggleCaptain(Player player) {
    if (!contains(player)) return;
    _captainId = _captainId == player.id ? null : player.id;
    if (_viceCaptainId == _captainId) _viceCaptainId = null;
  }

  void toggleViceCaptain(Player player) {
    if (!contains(player)) return;
    _viceCaptainId = _viceCaptainId == player.id ? null : player.id;
    if (_captainId == _viceCaptainId) _captainId = null;
  }

  bool get isComplete => nextStep == null;

  /// What is still missing, or null when the team can be saved.
  String? get nextStep {
    final missing = teamSize - count;
    if (missing > 0) {
      return 'Pick $missing more ${missing == 1 ? 'player' : 'players'}';
    }
    if (_captainId == null) return 'Choose a captain (C)';
    if (_viceCaptainId == null) return 'Choose a vice-captain (VC)';
    return null;
  }
}
