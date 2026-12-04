import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kapson_hrms/core/bloc/load_cubit.dart';
import 'package:kapson_hrms/core/error/app_exception.dart';
import 'package:kapson_hrms/core/network/api_client.dart';
import 'package:kapson_hrms/features/notifications/domain/notification_models.dart';
import 'package:kapson_hrms/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

void main() {
  late MockNotificationsRepository repository;

  setUp(() {
    repository = MockNotificationsRepository();
    when(() => repository.list(cursor: null))
        .thenAnswer((_) async => CursorPage(items: notifications, nextCursor: 'c2', hasMore: true));
  });

  blocTest<NotificationsCubit, LoadState<NotificationFeed>>(
    'loads the first page',
    build: () => NotificationsCubit(repository),
    act: (cubit) => cubit.load(),
    verify: (cubit) {
      expect(cubit.state.data!.items, notifications);
      expect(cubit.state.data!.unreadCount, 1);
    },
  );

  blocTest<NotificationsCubit, LoadState<NotificationFeed>>(
    'appends the next page without duplicates',
    setUp: () => when(() => repository.list(cursor: 'c2')).thenAnswer((_) async => CursorPage(
          items: [notifications.first, NotificationItem(id: 'n3', title: 'Older')],
        )),
    build: () => NotificationsCubit(repository),
    act: (cubit) async {
      await cubit.load();
      await cubit.loadMore();
    },
    verify: (cubit) {
      expect(cubit.state.data!.items.map((i) => i.id), ['n1', 'n2', 'n3']);
      expect(cubit.state.data!.hasMore, isFalse);
    },
  );

  blocTest<NotificationsCubit, LoadState<NotificationFeed>>(
    'marks a notification read straight away',
    setUp: () => when(() => repository.markRead(['n1'])).thenAnswer((_) async {}),
    build: () => NotificationsCubit(repository),
    act: (cubit) async {
      await cubit.load();
      await cubit.markRead(notifications.first);
    },
    verify: (cubit) {
      expect(cubit.state.data!.unreadCount, 0);
      verify(() => repository.markRead(['n1'])).called(1);
    },
  );

  blocTest<NotificationsCubit, LoadState<NotificationFeed>>(
    'puts a notification back when the delete is refused',
    setUp: () => when(() => repository.delete('n1')).thenThrow(const NetworkException()),
    build: () => NotificationsCubit(repository),
    act: (cubit) async {
      await cubit.load();
      expect(await cubit.delete(notifications.first), isA<NetworkException>());
    },
    verify: (cubit) => expect(cubit.state.data!.items.map((i) => i.id), ['n1', 'n2']),
  );

  group('UnreadCountCubit', () {
    blocTest<UnreadCountCubit, int>(
      'counts unread notifications',
      build: () => UnreadCountCubit(repository),
      act: (cubit) => cubit.refresh(),
      expect: () => [1],
    );

    blocTest<UnreadCountCubit, int>(
      'keeps the last count when offline',
      setUp: () => when(() => repository.list(cursor: null)).thenThrow(const NetworkException()),
      build: () => UnreadCountCubit(repository),
      act: (cubit) => cubit.refresh(),
      expect: () => <int>[],
    );
  });
}
