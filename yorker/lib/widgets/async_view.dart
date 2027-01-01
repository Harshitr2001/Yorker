import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/services/api.client.dart';
import 'package:yorker/theme.dart';
import 'package:yorker/widgets/slow_server_hint.dart';

/// Shows an [AsyncValue] with the same loading, error, empty and
/// pull-to-refresh behaviour on every screen.
class AsyncView<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Future<T> Function() onRefresh;

  /// Builds the content. Must return a scrollable for pull-to-refresh to work.
  final Widget Function(T data) builder;

  /// Returns the widget to show when there is nothing to list, or null.
  final Widget? Function(T data)? emptyBuilder;

  const AsyncView({
    super.key,
    required this.value,
    required this.onRefresh,
    required this.builder,
    this.emptyBuilder,
  });

  Future<void> _refresh() async {
    try {
      await onRefresh();
    } catch (_) {
      // The provider now holds the error, and build() shows it.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (value.hasError && !value.isLoading) {
      return MessageView(
        icon: Icons.cloud_off_rounded,
        title: "That didn't load",
        message: switch (value.error) {
          ApiException(:final message) => message,
          _ => 'Something went wrong. Please try again.',
        },
        action: FilledButton(
          onPressed: _refresh,
          child: const Text('Try again'),
        ),
      );
    }
    if (!value.hasValue) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [CircularProgressIndicator(), SlowServerHint()],
        ),
      );
    }

    final data = value.requireValue;
    final empty = emptyBuilder?.call(data);
    return RefreshIndicator(
      color: AppColors.green,
      onRefresh: _refresh,
      child: empty == null
          ? builder(data)
          : CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverFillRemaining(hasScrollBody: false, child: empty),
              ],
            ),
    );
  }
}

/// A centred message for empty and error states.
class MessageView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.muted),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}

/// Replaces any visible snack bar, so repeated taps never queue up messages.
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
