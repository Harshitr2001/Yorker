import 'package:flutter/material.dart';
import 'package:yorker/models/match.dart';
import 'package:yorker/models/team.dart';
import 'package:yorker/theme.dart';
import 'package:yorker/widgets/network_images.dart';

/// Both teams of a match, side by side.
class MatchTeams extends StatelessWidget {
  final Match match;

  const MatchTeams({super.key, required this.match});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _TeamColumn(team: match.teamA)),
        const Padding(
          padding: EdgeInsets.only(top: 18),
          child: Text(
            'vs',
            style:
                TextStyle(fontWeight: FontWeight.w500, color: AppColors.muted),
          ),
        ),
        Expanded(child: _TeamColumn(team: match.teamB)),
      ],
    );
  }
}

class _TeamColumn extends StatelessWidget {
  final Team team;

  const _TeamColumn({required this.team});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TeamLogo(team: team, size: 56),
        const SizedBox(height: 8),
        Text(
          team.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600, height: 1.3),
        ),
      ],
    );
  }
}

/// An icon followed by a line of secondary text.
class IconLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const IconLine({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.muted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}
