import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/models/match.dart';
import 'package:yorker/providers/match.provider.dart';
import 'package:yorker/screens/create_team.dart';
import 'package:yorker/screens/match_leader_board.dart';
import 'package:yorker/screens/match_user_teams.dart';
import 'package:yorker/theme.dart';
import 'package:yorker/utils/format.dart';
import 'package:yorker/widgets/async_view.dart';
import 'package:yorker/widgets/badges.dart';
import 'package:yorker/widgets/match_teams.dart';

class MatchListScreen extends ConsumerWidget {
  final String tournamentId;
  final String tournamentName;

  const MatchListScreen({
    super.key,
    required this.tournamentId,
    required this.tournamentName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tournamentName),
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: AppColors.onInkMuted,
            indicatorColor: AppColors.mint,
            dividerColor: Colors.transparent,
            tabs: [Tab(text: 'Upcoming'), Tab(text: 'Completed')],
          ),
        ),
        body: TabBarView(
          children: [
            _MatchList(tournamentId: tournamentId, showCompleted: false),
            _MatchList(tournamentId: tournamentId, showCompleted: true),
          ],
        ),
      ),
    );
  }
}

class _MatchList extends ConsumerWidget {
  final String tournamentId;
  final bool showCompleted;

  const _MatchList({required this.tournamentId, required this.showCompleted});

  /// Soonest first for upcoming matches, latest first for completed ones.
  List<Match> _visible(List<Match> matches) {
    final visible =
        matches.where((match) => match.isCompleted == showCompleted).toList();
    visible.sort((a, b) =>
        showCompleted ? b.date.compareTo(a.date) : a.date.compareTo(b.date));
    return visible;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = matchesProvider(tournamentId);
    return AsyncView(
      value: ref.watch(provider).whenData(_visible),
      onRefresh: () => ref.refresh(provider.future),
      emptyBuilder: (matches) => matches.isEmpty
          ? MessageView(
              icon: Icons.event_busy_outlined,
              title: showCompleted
                  ? 'No completed matches yet'
                  : 'No upcoming matches',
              message: showCompleted
                  ? 'Results and leaderboards show up here.'
                  : "They'll show up here once the fixtures are out.",
            )
          : null,
      builder: (matches) => ListView.separated(
        key: PageStorageKey(showCompleted),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: matches.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, index) => MatchCard(match: matches[index]),
      ),
    );
  }
}

class MatchCard extends StatelessWidget {
  final Match match;

  const MatchCard({super.key, required this.match});

  void _openMyTeams(BuildContext context) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) =>
          UserTeamsListPage(matchId: match.id, isCompleted: match.isCompleted),
    ));
  }

  Future<void> _createTeam(BuildContext context) async {
    final created = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => CreateTeam(matchId: match.id)));
    if (created == true && context.mounted) _openMyTeams(context);
  }

  void _openLeaderboard(BuildContext context) {
    Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => MatchLeaderBoard(matchId: match.id)));
  }

  @override
  Widget build(BuildContext context) {
    final teamNames = '${match.teamA.name} vs ${match.teamB.name}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatMatchTime(match.date),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
                StatusPill(status: match.status),
              ],
            ),
            // Most names just repeat the teams; show the ones that don't.
            if (match.name != teamNames)
              Text(match.name,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            MatchTeams(match: match),
            const SizedBox(height: 16),
            IconLine(icon: Icons.location_on_outlined, text: match.venue),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _openMyTeams(context),
                    child: const Text('My teams'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: match.isCompleted
                      ? FilledButton(
                          onPressed: () => _openLeaderboard(context),
                          child: const Text('Leaderboard'),
                        )
                      : FilledButton(
                          onPressed: () => _createTeam(context),
                          child: const Text('Create team'),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
