import 'package:intl/intl.dart';

/// `Sat, 27 Mar · 7:30 PM`, in the device's time zone.
String formatMatchTime(DateTime date) =>
    DateFormat('EEE, d MMM · h:mm a').format(date.toLocal());

/// `27 Mar – 30 May 2027`
String formatDateRange(DateTime start, DateTime end) {
  final from = start.toLocal();
  final to = end.toLocal();
  final startFormat = from.year == to.year ? 'd MMM' : 'd MMM yyyy';
  return '${DateFormat(startFormat).format(from)} – ${DateFormat('d MMM yyyy').format(to)}';
}

/// `444` or `474.5`: captain multipliers can give half points.
String formatPoints(num? points) => NumberFormat('0.#').format(points ?? 0);

String playerRoleLabel(String role) => switch (role) {
      'batsman' => 'Batter',
      'bowler' => 'Bowler',
      'allrounder' => 'All-rounder',
      'wicketkeeper' => 'Wicketkeeper',
      _ => role,
    };

String countLabel(int count, String singular, String plural) =>
    '$count ${count == 1 ? singular : plural}';
