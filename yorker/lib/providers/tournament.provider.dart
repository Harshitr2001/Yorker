import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/models/tournament.dart';
import 'package:yorker/repository/tournament.repository.dart';
import 'package:yorker/services/api.client.dart';

final tournamentRepositoryProvider =
    Provider((ref) => TournamentRepository(ref.watch(apiClientProvider)));

final tournamentsProvider = FutureProvider.autoDispose<List<Tournament>>(
    (ref) => ref.watch(tournamentRepositoryProvider).fetchTournaments());
