import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/models/leaderboard_entry.dart';
import 'package:yorker/providers/match.provider.dart';
import 'package:yorker/screens/public_user_team_detail.dart';
import 'package:yorker/theme.dart';
import 'package:yorker/utils/format.dart';
import 'package:yorker/widgets/async_view.dart';

class MatchLeaderBoard extends ConsumerWidget {
  final String matchId;

  const MatchLeaderBoard({super.key, required this.matchId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = leaderboardProvider(matchId);
    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: AsyncView(
        value: ref.watch(provider),
        onRefresh: () => ref.refresh(provider.future),
        emptyBuilder: (entries) => entries.isEmpty
            ? const MessageView(
                icon: Icons.leaderboard_outlined,
                title: 'No one played this match',
                message: 'Teams that enter a match are ranked here.',
              )
            : null,
        builder: (entries) => ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, index) => _LeaderboardRow(
            entry: entries[index],
            rank: _rankOf(entries, index),
          ),
        ),
      ),
    );
  }

  /// Equal points share a rank (1, 1, 3), as the backend does.
  int _rankOf(List<LeaderboardEntry> entries, int index) =>
      entries.indexWhere(
          (entry) => entry.totalPoints == entries[index].totalPoints) +
      1;
}

class _LeaderboardRow extends StatelessWidget {
  final LeaderboardEntry entry;
  final int rank;

  const _LeaderboardRow({required this.entry, required this.rank});

  @override
  Widget build(BuildContext context) {
    final isWinner = rank == 1;
    return Card(
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => PublicTeamDetailsPage(
            teamId: entry.teamId,
            title: "${entry.userName}'s team",
          ),
        )),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                height: 36,
                constraints: const BoxConstraints(minWidth: 36),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isWinner ? AppColors.gold : AppColors.background,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$rank',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  entry.userName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${formatPoints(entry.totalPoints)} pts',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
