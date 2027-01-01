import 'package:yorker/models/tournament.dart';
import 'package:yorker/services/api.client.dart';

class TournamentRepository {
  final ApiClient _api;

  TournamentRepository(this._api);

  Future<List<Tournament>> fetchTournaments() async {
    final List<dynamic> data = await _api.get('/tournament/all');
    return data.map((json) => Tournament.fromJson(json)).toList();
  }
}
