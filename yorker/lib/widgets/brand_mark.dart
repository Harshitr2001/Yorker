import 'package:flutter/material.dart';
import 'package:yorker/theme.dart';

/// The Yorker name and icon, for dark backgrounds.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.sports_cricket, size: 72, color: AppColors.mint),
        SizedBox(height: 12),
        Text(
          'Yorker',
          style: TextStyle(
            fontSize: 36,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        Text(
          'Your ultimate cricket fantasy',
          style: TextStyle(fontSize: 15, color: AppColors.onInkMuted),
        ),
      ],
    );
  }
}
