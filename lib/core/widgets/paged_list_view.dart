import 'package:material_ui/material_ui.dart';

import '../app_theme.dart';
import '../state/paged_list.dart';
import 'app_feedback.dart';

/// A list that asks for its next page when the user nears the bottom.
///
/// The trigger is the footer itself: a `ListView` only builds rows that are
/// on screen or just below it, so the footer being built means the end of
/// what is loaded is in reach. That also covers a first page too short to
/// scroll, where no scroll event would ever fire.
class PagedListView<T> extends StatelessWidget {
  const PagedListView({
    required this.list,
    required this.onLoadMore,
    required this.itemBuilder,
    required this.separatorBuilder,
    this.padding,
    super.key,
  });

  final PagedList<T> list;
  final VoidCallback onLoadMore;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final IndexedWidgetBuilder separatorBuilder;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      // Scrollable even when short, so pull-to-refresh still works.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      itemCount: list.items.length + 1,
      separatorBuilder: separatorBuilder,
      itemBuilder: (context, index) => index == list.items.length
          ? _PagedFooter(list: list, onLoadMore: onLoadMore)
          : itemBuilder(context, list.items[index]),
    );
  }
}

class _PagedFooter extends StatelessWidget {
  const _PagedFooter({required this.list, required this.onLoadMore});

  final PagedList<Object?> list;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context) {
    final error = list.loadMoreError;

    if (error != null) {
      // No automatic retry: a failing network would otherwise loop.
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          children: [
            Text(
              describeError(error),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            TextButton(onPressed: onLoadMore, child: const Text('Try again')),
          ],
        ),
      );
    }

    if (list.hasMore) {
      // After the frame: a provider may not change while widgets build.
      if (!list.isLoadingMore) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onLoadMore());
      }

      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        'All ${list.items.length} shown',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
      ),
    );
  }
}
