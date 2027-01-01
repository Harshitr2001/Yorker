import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/models/user_team.dart';
import 'package:yorker/models/user_team_player.dart';
import 'package:yorker/providers/user.team.provider.dart';
import 'package:yorker/theme.dart';
import 'package:yorker/utils/format.dart';
import 'package:yorker/widgets/async_view.dart';
import 'package:yorker/widgets/badges.dart';
import 'package:yorker/widgets/match_teams.dart';
import 'package:yorker/widgets/network_images.dart';

class PublicTeamDetailsPage extends ConsumerWidget {
  final String teamId;
  final String title;

  const PublicTeamDetailsPage({
    super.key,
    required this.teamId,
    this.title = 'Team details',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = teamDetailsProvider(teamId);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AsyncView(
        value: ref.watch(provider),
        onRefresh: () => ref.refresh(provider.future),
        builder: (team) {
          final isScored = team.isScoredComputed ?? false;
          final players = _sorted(team.players ?? [], isScored);
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _MatchSummary(team: team, isScored: isScored),
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
                child: Text(
                  'Players',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ),
              for (final player in players)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _TeamPlayerTile(player: player, isScored: isScored),
                ),
            ],
          );
        },
      ),
    );
  }

  /// Top scorers first; before the match, captain and vice-captain first.
  List<UserTeamPlayer> _sorted(List<UserTeamPlayer> players, bool isScored) {
    int leaderOrder(UserTeamPlayer player) => player.isCaptain ?? false
        ? 0
        : player.isViceCaptain ?? false
            ? 1
            : 2;

    return [...players]..sort((a, b) {
        final byPoints =
            isScored ? (b.points ?? 0).compareTo(a.points ?? 0) : 0;
        if (byPoints != 0) return byPoints;
        final byLeader = leaderOrder(a).compareTo(leaderOrder(b));
        return byLeader != 0
            ? byLeader
            : a.player.name.compareTo(b.player.name);
      });
  }
}

class _MatchSummary extends StatelessWidget {
  final UserTeam team;
  final bool isScored;

  const _MatchSummary({required this.team, required this.isScored});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                MatchTeams(match: team.match),
                const SizedBox(height: 16),
                IconLine(
                    icon: Icons.schedule,
                    text: formatMatchTime(team.match.date)),
                const SizedBox(height: 4),
                IconLine(
                    icon: Icons.location_on_outlined, text: team.match.venue),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            color: AppColors.ink,
            padding: const EdgeInsets.all(16),
            child: isScored
                ? Row(
                    children: [
                      _Result(
                          label: 'Points',
                          value: formatPoints(team.pointsObtained)),
                      _Result(label: 'Rank', value: '#${team.leaderBoardRank}'),
                    ],
                  )
                : const Text(
                    'Points and rank appear here after the match.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.onInkMuted),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Result extends StatelessWidget {
  final String label;
  final String value;

  const _Result({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: AppColors.mint,
            ),
          ),
          Text(label, style: const TextStyle(color: AppColors.onInkMuted)),
        ],
      ),
    );
  }
}

class _TeamPlayerTile extends StatelessWidget {
  final UserTeamPlayer player;
  final bool isScored;

  const _TeamPlayerTile({required this.player, required this.isScored});

  @override
  Widget build(BuildContext context) {
    final details = player.player;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            PlayerAvatar(name: details.name, photo: details.photo),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    details.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, height: 1.3),
                  ),
                  Text(
                    isScored
                        ? '${countLabel(player.runs, 'run', 'runs')} · ${countLabel(player.wickets, 'wicket', 'wickets')}'
                        : '${playerRoleLabel(details.role)} · ${details.credits} cr',
                    style:
                        const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            if (player.isCaptain ?? false) const LeaderBadge.captain(),
            if (player.isViceCaptain ?? false) const LeaderBadge.viceCaptain(),
            if (isScored)
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  '${formatPoints(player.points)} pts',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
