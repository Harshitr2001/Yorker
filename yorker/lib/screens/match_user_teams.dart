import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/models/user_team.dart';
import 'package:yorker/models/user_team_player.dart';
import 'package:yorker/providers/user.team.provider.dart';
import 'package:yorker/screens/create_team.dart';
import 'package:yorker/screens/public_user_team_detail.dart';
import 'package:yorker/theme.dart';
import 'package:yorker/utils/format.dart';
import 'package:yorker/widgets/async_view.dart';
import 'package:yorker/widgets/badges.dart';

class UserTeamsListPage extends ConsumerWidget {
  final String matchId;
  final bool isCompleted;

  const UserTeamsListPage({
    super.key,
    required this.matchId,
    this.isCompleted = false,
  });

  void _createTeam(BuildContext context) {
    // CreateTeam refreshes this list when it saves.
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => CreateTeam(matchId: matchId)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = userTeamsProvider(matchId);
    final userTeams = ref.watch(provider);
    final hasTeams = userTeams.valueOrNull?.isNotEmpty ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('My teams')),
      floatingActionButton: hasTeams && !isCompleted
          ? FloatingActionButton.extended(
              onPressed: () => _createTeam(context),
              icon: const Icon(Icons.add),
              label: const Text('New team'),
            )
          : null,
      body: AsyncView(
        value: userTeams,
        onRefresh: () => ref.refresh(provider.future),
        emptyBuilder: (teams) => teams.isEmpty
            ? MessageView(
                icon: Icons.groups_outlined,
                title: 'No teams for this match',
                message: isCompleted
                    ? 'This match is over, so new teams are closed.'
                    : 'Pick 11 players and a captain to get in the game.',
                action: isCompleted
                    ? null
                    : FilledButton(
                        onPressed: () => _createTeam(context),
                        child: const Text('Create team'),
                      ),
              )
            : null,
        builder: (teams) => ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          // Leaves room to scroll the last card clear of the button.
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          itemCount: teams.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, index) =>
              _UserTeamCard(team: teams[index], name: 'Team ${index + 1}'),
        ),
      ),
    );
  }
}

class _UserTeamCard extends StatelessWidget {
  final UserTeam team;
  final String name;

  const _UserTeamCard({required this.team, required this.name});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PublicTeamDetailsPage(teamId: team.id, title: name),
        )),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (team.isScoredComputed ?? false)
                    Text(
                      '#${team.leaderBoardRank} · ${formatPoints(team.pointsObtained)} pts',
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, color: AppColors.green),
                    ),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
              const SizedBox(height: 12),
              _Leader(badge: const LeaderBadge.captain(), player: team.captain),
              const SizedBox(height: 8),
              _Leader(
                  badge: const LeaderBadge.viceCaptain(),
                  player: team.viceCaptain),
            ],
          ),
        ),
      ),
    );
  }
}

class _Leader extends StatelessWidget {
  final LeaderBadge badge;
  final UserTeamPlayer? player;

  const _Leader({required this.badge, required this.player});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        badge,
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            player?.player.name ?? 'Not set',
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
