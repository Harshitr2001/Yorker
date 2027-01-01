import 'dart:async';
import 'package:flutter/material.dart';
import 'package:yorker/theme.dart';

/// Explains a long wait. The free server sleeps when nobody uses it and takes
/// about a minute to wake, so this appears only once loading is clearly slow.
class SlowServerHint extends StatefulWidget {
  static const delay = Duration(seconds: 5);

  final Color color;

  const SlowServerHint({super.key, this.color = AppColors.muted});

  @override
  State<SlowServerHint> createState() => _SlowServerHintState();
}

class _SlowServerHintState extends State<SlowServerHint> {
  late final Timer _timer;
  bool _isVisible = false;

  @override
  void initState() {
    super.initState();
    _timer =
        Timer(SlowServerHint.delay, () => setState(() => _isVisible = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isVisible) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Semantics(
        liveRegion: true,
        child: Text(
          'Waking up the server. This can take a minute.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: widget.color),
        ),
      ),
    );
  }
}
