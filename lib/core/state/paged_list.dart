import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_envelope.dart';

/// Every page of a server list loaded so far, plus where loading the next
/// one stands. What an infinite-scroll screen renders.
class PagedList<T> {
  const PagedList({
    required this.items,
    required this.page,
    required this.total,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreError,
  });

  /// The pages in order, merged into one list. A row that shows up on two
  /// pages — the list is newest first, so a client added mid-scroll pushes
  /// everything down by one — is kept once, where it first appeared.
  factory PagedList.of(List<Paginated<T>> pages, Object Function(T) keyOf) {
    final seen = <Object>{};
    final items = <T>[
      for (final page in pages)
        for (final item in page.items)
          if (seen.add(keyOf(item))) item,
    ];
    final last = pages.last;

    return PagedList<T>(
      items: items,
      page: last.page,
      total: last.total,
      hasMore: last.hasMore,
    );
  }

  final List<T> items;

  /// The last page loaded; the next request asks for `page + 1`.
  final int page;
  final int total;
  final bool hasMore;
  final bool isLoadingMore;

  /// Why the last "load more" failed, shown in the footer with a retry. The
  /// rows already loaded stay on screen.
  final Object? loadMoreError;

  PagedList<T> append(Paginated<T> next, Object Function(T) keyOf) {
    final seen = items.map(keyOf).toSet();

    return PagedList<T>(
      items: [...items, ...next.items.where((item) => seen.add(keyOf(item)))],
      page: next.page,
      total: next.total,
      hasMore: next.hasMore,
    );
  }

  PagedList<T> loadingMore() => PagedList<T>(
    items: items,
    page: page,
    total: total,
    hasMore: hasMore,
    isLoadingMore: true,
  );

  PagedList<T> failed(Object error) => PagedList<T>(
    items: items,
    page: page,
    total: total,
    hasMore: hasMore,
    loadMoreError: error,
  );
}

/// A server list that grows a page at a time as the user scrolls.
///
/// A subclass watches whatever its list depends on (the search box) in
/// [build] and then returns [loadFirst]; [fetchPage] reads those same values
/// with `ref.read`, because it also runs outside `build`.
abstract class PagedNotifier<T> extends AsyncNotifier<PagedList<T>> {
  /// Bumped on every rebuild and reload, so a page that arrives for a list
  /// that has since been replaced — a new search, a pull to refresh — is
  /// dropped instead of being appended to the wrong rows.
  int _generation = 0;

  Future<Paginated<T>> fetchPage(int page);

  /// What makes two rows the same row, for dropping duplicates across pages.
  Object keyOf(T item);

  Future<PagedList<T>> loadFirst() async {
    _generation++;

    return PagedList.of([await fetchPage(1)], keyOf);
  }

  /// Appends the next page. Safe to call as often as the list likes: it does
  /// nothing while a page is already on its way or when there is no more.
  Future<void> loadMore() async {
    final current = state.value;

    if (current == null ||
        state.isLoading ||
        !current.hasMore ||
        current.isLoadingMore) {
      return;
    }

    final generation = _generation;
    state = AsyncData(current.loadingMore());

    try {
      final next = await fetchPage(current.page + 1);
      if (!ref.mounted || generation != _generation) return;

      state = AsyncData(current.append(next, keyOf));
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;

      state = AsyncData(current.failed(error));
    }
  }

  /// Re-fetches every page loaded so far, keeping the rows on screen until
  /// the fresh ones arrive — so a change deep in the list (a call logged on
  /// row 60) does not throw the user back to the top.
  Future<void> reload() async {
    final current = state.value;

    if (current == null || state.isLoading) {
      ref.invalidateSelf();
      return;
    }

    final generation = ++_generation;

    try {
      final pages = await Future.wait([
        for (var page = 1; page <= current.page; page++) fetchPage(page),
      ]);
      if (!ref.mounted || generation != _generation) return;

      state = AsyncData(PagedList.of(pages, keyOf));
    } catch (_) {
      if (!ref.mounted || generation != _generation) return;

      // Fall back to a plain reload, which shows the error screen with retry.
      ref.invalidateSelf();
    }
  }
}
