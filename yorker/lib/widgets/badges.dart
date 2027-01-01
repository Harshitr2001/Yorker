import 'package:flutter/material.dart';
import 'package:yorker/theme.dart';

/// Upcoming / Live / Completed, for matches and tournaments.
class StatusPill extends StatelessWidget {
  final String status;

  const StatusPill({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground) = switch (status) {
      'scheduled' || 'upcoming' => (
          'Upcoming',
          AppColors.mintSoft,
          AppColors.green
        ),
      'live' || 'ongoing' => (
          'Live',
          const Color(0xFFFDE9EA),
          AppColors.danger
        ),
      'completed' => ('Completed', AppColors.background, AppColors.muted),
      _ => (status, AppColors.background, AppColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 12, fontWeight: FontWeight.w600, color: foreground),
      ),
    );
  }
}

/// The C / VC marker. With [onTap] it becomes a toggle.
class LeaderBadge extends StatelessWidget {
  final bool isCaptain;
  final bool isActive;
  final VoidCallback? onTap;

  const LeaderBadge.captain({super.key, this.isActive = true, this.onTap})
      : isCaptain = true;
  const LeaderBadge.viceCaptain({super.key, this.isActive = true, this.onTap})
      : isCaptain = false;

  @override
  Widget build(BuildContext context) {
    final circle = Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive ? AppColors.ink : Colors.transparent,
        border: Border.all(color: isActive ? AppColors.ink : AppColors.muted),
      ),
      child: Text(
        isCaptain ? 'C' : 'VC',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isActive ? AppColors.mint : AppColors.muted,
        ),
      ),
    );

    return Semantics(
      label: isCaptain ? 'Captain' : 'Vice-captain',
      button: onTap != null,
      selected: isActive,
      excludeSemantics: true,
      onTap: onTap,
      child: onTap == null
          ? circle
          : InkResponse(
              onTap: onTap,
              radius: 24,
              child: Padding(padding: const EdgeInsets.all(6), child: circle),
            ),
    );
  }
}
