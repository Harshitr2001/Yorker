import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/models/match.dart';
import 'package:yorker/models/player.dart';
import 'package:yorker/models/team.dart';
import 'package:yorker/models/team_selection.dart';
import 'package:yorker/providers/match.provider.dart';
import 'package:yorker/providers/user.team.provider.dart';
import 'package:yorker/services/api.client.dart';
import 'package:yorker/theme.dart';
import 'package:yorker/utils/format.dart';
import 'package:yorker/widgets/async_view.dart';
import 'package:yorker/widgets/badges.dart';
import 'package:yorker/widgets/network_images.dart';

/// Builds a fantasy team for a match. Pops with `true` once it is saved.
class CreateTeam extends ConsumerStatefulWidget {
  final String matchId;

  const CreateTeam({super.key, required this.matchId});

  @override
  ConsumerState<CreateTeam> createState() => _CreateTeamState();
}

class _CreateTeamState extends ConsumerState<CreateTeam> {
  final _selection = TeamSelection();
  bool _isSaving = false;

  void _togglePlayer(Player player) {
    if (_selection.contains(player)) {
      setState(() => _selection.remove(player));
      return;
    }
    final blockReason = _selection.add(player);
    if (blockReason == null) {
      setState(() {});
    } else {
      showMessage(context, blockReason);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(userTeamRepositoryProvider)
          .createTeam(widget.matchId, _selection);
      ref.invalidate(userTeamsProvider(widget.matchId));
      if (!mounted) return;
      showMessage(context, 'Team saved. Good luck!');
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      showMessage(context, error.message);
    }
  }

  Future<void> _confirmDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard this team?'),
        content: Text(
            "You've picked ${countLabel(_selection.count, 'player', 'players')}. "
            "Your picks won't be saved."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final provider = matchWithPlayersProvider(widget.matchId);
    final match = ref.watch(provider);

    return PopScope(
      canPop: _selection.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_isSaving) _confirmDiscard();
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(title: const Text('Create team')),
          body: AsyncView(
            value: match,
            onRefresh: () => ref.refresh(provider.future),
            emptyBuilder: (match) => (match.players ?? []).isEmpty
                ? const MessageView(
                    icon: Icons.groups_outlined,
                    title: 'Squads not announced',
                    message: 'Check back closer to the match.',
                  )
                : null,
            builder: _buildPicker,
          ),
          bottomNavigationBar: (match.valueOrNull?.players ?? []).isEmpty
              ? null
              : _SaveBar(
                  nextStep: _selection.nextStep,
                  isSaving: _isSaving,
                  onSave: _save,
                ),
        ),
      ),
    );
  }

  Widget _buildPicker(Match match) {
    final teams = [match.teamA, match.teamB];
    return Column(
      children: [
        _SelectionSummary(selection: _selection, teams: teams),
        ColoredBox(
          color: Colors.white,
          child: TabBar(
            labelColor: AppColors.ink,
            unselectedLabelColor: AppColors.muted,
            indicatorColor: AppColors.green,
            dividerColor: AppColors.border,
            labelStyle: const TextStyle(
                fontFamily: 'Poppins', fontWeight: FontWeight.w600),
            tabs: [
              for (final team in teams)
                Tab(child: Text(team.name, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            children: [
              for (final team in teams)
                _SquadList(
                  key: PageStorageKey(team.id),
                  players: match.players!
                      .where((player) => player.teamId == team.id)
                      .toList(),
                  selection: _selection,
                  onToggle: _togglePlayer,
                  onCaptain: (player) =>
                      setState(() => _selection.toggleCaptain(player)),
                  onViceCaptain: (player) =>
                      setState(() => _selection.toggleViceCaptain(player)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Players per side, credits left and overall progress.
class _SelectionSummary extends StatelessWidget {
  final TeamSelection selection;
  final List<Team> teams;

  const _SelectionSummary({required this.selection, required this.teams});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.ink,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: 'Players',
                  value: '${selection.count}/${TeamSelection.teamSize}',
                ),
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TeamLogo(team: teams[0], size: 32),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '${selection.countFrom(teams[0].id)} – ${selection.countFrom(teams[1].id)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      TeamLogo(team: teams[1], size: 32),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'Credits left',
                  value: '${selection.creditsLeft}',
                  alignEnd: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < TeamSelection.teamSize; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 6,
                    margin: EdgeInsets.only(left: i == 0 ? 0 : 3),
                    decoration: BoxDecoration(
                      color: i < selection.count
                          ? AppColors.mint
                          : AppColors.inkSoft,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;

  const _Stat({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignEnd ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment:
            alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  const TextStyle(fontSize: 12, color: AppColors.onInkMuted)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              height: 1.3,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// One side's squad, with a filter by playing role.
class _SquadList extends StatefulWidget {
  final List<Player> players;
  final TeamSelection selection;
  final ValueChanged<Player> onToggle;
  final ValueChanged<Player> onCaptain;
  final ValueChanged<Player> onViceCaptain;

  const _SquadList({
    super.key,
    required this.players,
    required this.selection,
    required this.onToggle,
    required this.onCaptain,
    required this.onViceCaptain,
  });

  @override
  State<_SquadList> createState() => _SquadListState();
}

class _SquadListState extends State<_SquadList>
    with AutomaticKeepAliveClientMixin {
  static const _filters = {
    null: 'All',
    'batsman': 'Batters',
    'bowler': 'Bowlers',
    'allrounder': 'All-rounders',
    'wicketkeeper': 'Keepers',
  };

  String? _role;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final players = _role == null
        ? widget.players
        : widget.players.where((player) => player.role == _role).toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(
            children: [
              for (final MapEntry(key: role, value: label) in _filters.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: _role == role,
                    showCheckmark: false,
                    backgroundColor: Colors.white,
                    selectedColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.border),
                    labelStyle: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _role == role ? Colors.white : AppColors.ink,
                    ),
                    onSelected: (_) => setState(() => _role = role),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            itemCount: players.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, index) {
              final player = players[index];
              final selection = widget.selection;
              return _PlayerTile(
                player: player,
                isSelected: selection.contains(player),
                isBlocked: !selection.contains(player) &&
                    selection.blockReason(player) != null,
                isCaptain: selection.captainId == player.id,
                isViceCaptain: selection.viceCaptainId == player.id,
                onToggle: () => widget.onToggle(player),
                onCaptain: () => widget.onCaptain(player),
                onViceCaptain: () => widget.onViceCaptain(player),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PlayerTile extends StatelessWidget {
  final Player player;
  final bool isSelected;
  final bool isBlocked;
  final bool isCaptain;
  final bool isViceCaptain;
  final VoidCallback onToggle;
  final VoidCallback onCaptain;
  final VoidCallback onViceCaptain;

  const _PlayerTile({
    required this.player,
    required this.isSelected,
    required this.isBlocked,
    required this.isCaptain,
    required this.isViceCaptain,
    required this.onToggle,
    required this.onCaptain,
    required this.onViceCaptain,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isSelected ? AppColors.mintSoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side:
            BorderSide(color: isSelected ? AppColors.green : AppColors.border),
      ),
      child: InkWell(
        onTap: onToggle,
        child: Opacity(
          opacity: isBlocked ? 0.5 : 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
            child: Row(
              children: [
                PlayerAvatar(name: player.name, photo: player.photo),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        player.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, height: 1.3),
                      ),
                      Text(
                        '${playerRoleLabel(player.role)} · ${player.credits} cr',
                        style: const TextStyle(
                            fontSize: 13, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                if (isSelected) ...[
                  LeaderBadge.captain(isActive: isCaptain, onTap: onCaptain),
                  LeaderBadge.viceCaptain(
                      isActive: isViceCaptain, onTap: onViceCaptain),
                ],
                IconButton(
                  tooltip: isSelected
                      ? 'Remove ${player.name}'
                      : 'Add ${player.name}',
                  icon: Icon(
                    isSelected
                        ? Icons.remove_circle_outline
                        : Icons.add_circle_outline,
                    color: isSelected ? AppColors.danger : AppColors.green,
                  ),
                  onPressed: onToggle,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Says what is missing, then lets the team be saved.
class _SaveBar extends StatelessWidget {
  final String? nextStep;
  final bool isSaving;
  final VoidCallback onSave;

  const _SaveBar({
    required this.nextStep,
    required this.isSaving,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final canSave = nextStep == null && !isSaving;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: FilledButton(
            onPressed: canSave ? onSave : null,
            child: Text(isSaving ? 'Saving…' : nextStep ?? 'Save team'),
          ),
        ),
      ),
    );
  }
}
