class LeaderboardEntry {
  final String teamId;
  final String userName;
  final num totalPoints;

  const LeaderboardEntry({
    required this.teamId,
    required this.userName,
    required this.totalPoints,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      teamId: json['teamId'],
      userName: json['userName'] ?? 'Unknown user',
      totalPoints: json['totalPoints'] ?? 0,
    );
  }
}
