import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/models/tournament.dart';
import 'package:yorker/providers/auth.provider.dart';
import 'package:yorker/providers/tournament.provider.dart';
import 'package:yorker/screens/login.dart';
import 'package:yorker/screens/matches.dart';
import 'package:yorker/theme.dart';
import 'package:yorker/utils/format.dart';
import 'package:yorker/widgets/async_view.dart';
import 'package:yorker/widgets/badges.dart';

class TournamentScreen extends ConsumerWidget {
  const TournamentScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text("You'll need your password to log back in."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await ref.read(authRepositoryProvider).logout();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournaments'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => _confirmLogout(context, ref),
          ),
        ],
      ),
      body: AsyncView(
        value: ref.watch(tournamentsProvider),
        onRefresh: () => ref.refresh(tournamentsProvider.future),
        emptyBuilder: (tournaments) => tournaments.isEmpty
            ? const MessageView(
                icon: Icons.emoji_events_outlined,
                title: 'No tournaments right now',
                message: 'Pull down to check again.',
              )
            : null,
        builder: (tournaments) => ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          itemCount: tournaments.length,
          separatorBuilder: (_, __) => const SizedBox(height: 16),
          itemBuilder: (_, index) =>
              TournamentCard(tournament: tournaments[index]),
        ),
      ),
    );
  }
}

class TournamentCard extends StatelessWidget {
  final Tournament tournament;

  const TournamentCard({super.key, required this.tournament});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => MatchListScreen(
            tournamentId: tournament.id,
            tournamentName: tournament.name,
          ),
        )),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 160,
              width: double.infinity,
              child: _TournamentBanner(logo: tournament.tournamentLogo),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tournament.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          formatDateRange(
                              tournament.startDate, tournament.endDate),
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  StatusPill(status: tournament.status),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, color: AppColors.muted),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TournamentBanner extends StatelessWidget {
  final String? logo;

  const _TournamentBanner({required this.logo});

  @override
  Widget build(BuildContext context) {
    const fallback = ColoredBox(
      color: AppColors.inkSoft,
      child: Icon(Icons.emoji_events_outlined, size: 56, color: AppColors.mint),
    );
    final url = logo;
    if (url == null || url.isEmpty) return fallback;
    return Image.network(
      url,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, __, ___) => fallback,
      frameBuilder: (_, child, frame, wasSynchronous) =>
          frame == null && !wasSynchronous ? fallback : child,
    );
  }
}
