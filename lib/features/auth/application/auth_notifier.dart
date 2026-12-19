import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';

/// 認証リポジトリのProvider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  try {
    return FirebaseAuthRepository();
  } catch (_) {
    return MockAuthRepository();
  }
});

/// 認証状態のStreamProvider
final authStateStreamProvider = StreamProvider<String?>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  return repo.authStateChanges;
});

/// Riverpod 3.x AsyncNotifier
class AuthNotifier extends AsyncNotifier<String?> {
  @override
  FutureOr<String?> build() async {
    final repo = ref.watch(authRepositoryProvider);
    return await repo.signInAnonymously();
  }

  Future<void> retry() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(authRepositoryProvider);
      return await repo.signInAnonymously();
    });
  }
}

final authNotifierProvider = AsyncNotifierProvider<AuthNotifier, String?>(() {
  return AuthNotifier();
});
