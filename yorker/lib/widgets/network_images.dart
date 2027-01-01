import 'package:flutter/material.dart';
import 'package:yorker/models/team.dart';
import 'package:yorker/theme.dart';

String _initials(String name) => name
    .split(' ')
    .where((word) => word.isNotEmpty)
    .take(3)
    .map((word) => word[0].toUpperCase())
    .join();

/// An image that falls back to initials while it loads or if it is missing.
class _ImageOrInitials extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  final BoxFit fit;

  const _ImageOrInitials({
    required this.url,
    required this.name,
    required this.size,
    required this.fit,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        _initials(name),
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: size * 0.3,
          fontWeight: FontWeight.w600,
          color: AppColors.muted,
        ),
      ),
    );
    final imageUrl = url;
    if (imageUrl == null || imageUrl.isEmpty) return fallback;

    return Image.network(
      imageUrl,
      width: size,
      height: size,
      fit: fit,
      excludeFromSemantics: true,
      errorBuilder: (_, __, ___) => fallback,
      frameBuilder: (_, child, frame, wasSynchronous) =>
          frame == null && !wasSynchronous ? fallback : child,
    );
  }
}

class PlayerAvatar extends StatelessWidget {
  final String name;
  final String? photo;
  final double size;

  const PlayerAvatar({
    super.key,
    required this.name,
    required this.photo,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: AppColors.background,
        child: _ImageOrInitials(
            url: photo, name: name, size: size, fit: BoxFit.cover),
      ),
    );
  }
}

class TeamLogo extends StatelessWidget {
  final Team team;
  final double size;

  const TeamLogo({super.key, required this.team, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: _ImageOrInitials(
          url: team.logo, name: team.name, size: size, fit: BoxFit.contain),
    );
  }
}
