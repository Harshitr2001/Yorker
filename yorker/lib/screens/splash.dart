import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/providers/auth.provider.dart';
import 'package:yorker/screens/login.dart';
import 'package:yorker/screens/tournaments.dart';
import 'package:yorker/services/api.client.dart';
import 'package:yorker/theme.dart';
import 'package:yorker/widgets/brand_mark.dart';
import 'package:yorker/widgets/slow_server_hint.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  /// Long enough for the brand to register without holding people up.
  static const _minimumDuration = Duration(milliseconds: 900);

  String? _error;

  @override
  void initState() {
    super.initState();
    _openFirstScreen();
  }

  Future<void> _openFirstScreen() async {
    final minimumDuration = Future<void>.delayed(_minimumDuration);
    try {
      final isLoggedIn =
          await ref.read(authRepositoryProvider).hasValidSession();
      await minimumDuration;
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) =>
            isLoggedIn ? const TournamentScreen() : const LoginPage(),
      ));
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  void _retry() {
    setState(() => _error = null);
    _openFirstScreen();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandMark(),
                const SizedBox(height: 40),
                if (error == null) ...[
                  const CircularProgressIndicator(color: AppColors.mint),
                  const SlowServerHint(color: AppColors.onInkMuted),
                ] else ...[
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                      onPressed: _retry, child: const Text('Try again')),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
