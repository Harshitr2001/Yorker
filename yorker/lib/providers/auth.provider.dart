import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yorker/repository/auth.repository.dart';
import 'package:yorker/services/api.client.dart';

final authRepositoryProvider =
    Provider((ref) => AuthRepository(ref.watch(apiClientProvider)));
