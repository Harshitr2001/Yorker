import 'package:flutter_test/flutter_test.dart';
import 'package:yorker/models/player.dart';
import 'package:yorker/models/team_selection.dart';
import 'fake_api.dart';

Player player(String teamId, int number, {int credits = 9}) =>
    Player.fromJson(playerJson(teamId, number, credits: credits));

void main() {
  late TeamSelection selection;

  setUp(() => selection = TeamSelection());

  void addPlayers(String teamId, int count, {int credits = 9}) {
    for (var i = 0; i < count; i++) {
      expect(selection.add(player(teamId, i, credits: credits)), isNull);
    }
  }

  test('removing the captaincy does not refund credits', () {
    final captain = player('A', 1);
    selection.add(captain);
    selection.toggleCaptain(captain);
    selection.toggleCaptain(captain);

    expect(selection.captainId, isNull);
    expect(selection.contains(captain), isTrue);
    expect(selection.creditsLeft, 91);
  });

  test('a player cannot be captain and vice-captain at once', () {
    final both = player('A', 1);
    selection.add(both);
    selection.toggleCaptain(both);
    selection.toggleViceCaptain(both);

    expect(selection.captainId, isNull);
    expect(selection.viceCaptainId, both.id);
  });

  test('removing a player clears their captaincy and returns the credits', () {
    final captain = player('A', 1);
    selection.add(captain);
    selection.toggleCaptain(captain);
    selection.remove(captain);

    expect(selection.captainId, isNull);
    expect(selection.creditsLeft, 100);
    expect(selection.isEmpty, isTrue);
  });

  test('allows 7 players from one side but not 8', () {
    addPlayers('A', 7);
    expect(selection.add(player('A', 7)), contains('at most 7'));
    expect(selection.count, 7);
  });

  test('refuses a player who costs more than the credits left', () {
    addPlayers('A', 6, credits: 11);
    addPlayers('B', 3, credits: 11);
    expect(selection.creditsLeft, 1);
    expect(selection.add(player('B', 9)), contains('you have 1 left'));
  });

  test('guides the user through every missing step', () {
    expect(selection.nextStep, 'Pick 11 more players');
    addPlayers('A', 6);
    addPlayers('B', 4);
    expect(selection.nextStep, 'Pick 1 more player');
    selection.add(player('B', 4));
    expect(selection.nextStep, contains('captain'));
    selection.toggleCaptain(player('A', 0));
    expect(selection.nextStep, contains('vice-captain'));
    selection.toggleViceCaptain(player('A', 1));
    expect(selection.isComplete, isTrue);
    expect(selection.add(player('A', 6)), contains('already have 11'));
  });
}
