import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/domain/book.dart';
import '../../bookshelf/application/bookshelf_notifier.dart';
import '../../bookshelf/domain/user_book.dart';
import '../data/delivery_repository.dart';
import '../domain/delivery.dart';

class DailyDeliveryNotifier extends AsyncNotifier<Delivery?> {
  @override
  FutureOr<Delivery?> build() async {
    final repository = ref.watch(deliveryRepositoryProvider);
    return await repository.getDailyDelivery();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(deliveryRepositoryProvider);
      return await repository.getDailyDelivery();
    });
  }

  Future<void> toggleFavorite(String deliveryId) async {
    final current = state.value;
    if (current == null || current.id != deliveryId) return;

    final updated = current.copyWith(isFavorite: !current.isFavorite);
    state = AsyncValue.data(updated);

    try {
      final repository = ref.read(deliveryRepositoryProvider);
      await repository.toggleFavorite(deliveryId, updated.isFavorite);
    } catch (_) {
      state = AsyncValue.data(current);
    }
  }

  Future<void> addBookToWishlist(Book book) async {
    await ref.read(bookshelfNotifierProvider.notifier).addBook(
      book,
      status: ReadingStatus.wantToRead,
      source: BookSource.delivery,
    );
  }
}

final dailyDeliveryNotifierProvider =
    AsyncNotifierProvider<DailyDeliveryNotifier, Delivery?>(() {
  return DailyDeliveryNotifier();
});
