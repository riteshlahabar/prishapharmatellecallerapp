import '../../../core/api/api_failure.dart';
import 'client_feed.dart';
import 'client_store.dart';

/// Keeps one signed-in rep's local client list equal to the server's.
///
/// It asks for the list's version first and fetches only when that moved,
/// and it stores a list only once every client has arrived.
class ClientSyncer {
  ClientSyncer({
    required this.userId,
    required this._feed,
    required this._store,
    required this._isSignedIn,
    this._now = DateTime.now,
  });

  final int userId;
  final ClientFeed _feed;
  final ClientStore _store;

  /// Whether the session this was made for is still the current one. Asked
  /// just before storing, so an answer that arrives after sign-out is not
  /// written back over the wipe.
  final bool Function() _isSignedIn;
  final DateTime Function() _now;

  /// How often a server that cannot report a version is read in full while
  /// the app simply stays open.
  static const fullReadEvery = Duration(minutes: 5);

  /// The server's maximum first. The smaller sizes are for reading again:
  /// see [_readAll].
  static const _pageSizes = [100, 90, 70, 50, 30];

  Future<void>? _running;
  bool _askedAgain = false;
  bool _scheduledOnly = true;

  /// Brings the copy up to date. While a sync is running this queues one
  /// more after it, however often it is called, because the running one may
  /// already have read past the change being asked about.
  ///
  /// [scheduled] marks the timer's own checks, which must not read the whole
  /// list each time from a server that cannot say whether it changed.
  Future<void> request({bool scheduled = false}) {
    _scheduledOnly = _scheduledOnly && scheduled;

    if (_running case final running?) {
      _askedAgain = true;
      return running;
    }

    return _running = _run();
  }

  /// Waits for the sync already running, or starts one.
  Future<void> join() => _running ?? request();

  Future<void> _run() async {
    try {
      while (true) {
        final scheduled = _scheduledOnly;
        _askedAgain = false;
        _scheduledOnly = true;

        try {
          await _syncOnce(scheduled: scheduled);
        } on Object {
          if (!_askedAgain) rethrow;
        }

        if (!_askedAgain) return;
      }
    } finally {
      _running = null;
    }
  }

  Future<void> _syncOnce({required bool scheduled}) async {
    if (!_isSignedIn()) return;

    final copy = await _store.syncOf(userId);
    final version = await _feed.version();

    if (copy != null) {
      if (version != null && version == copy.version) return;

      final age = _now().difference(copy.syncedAt).abs();
      if (version == null && scheduled && age < fullReadEvery) return;
    }

    final list = await _readAll(version);

    if (!_isSignedIn()) return;

    await _store.replace(
      userId,
      list.rows,
      version: list.version,
      syncedAt: _now(),
    );
  }

  /// Every client from one unchanged state of the server, or a failure.
  ///
  /// A read that saw the list change is thrown away. A read that saw no
  /// change can still miss a client: the server orders by creation time
  /// only, and clients imported in the same second may trade places between
  /// two pages. Those are read again with other page boundaries and merged
  /// until the number of different clients matches the server's total.
  Future<({List<Map<String, dynamic>> rows, String? version})> _readAll(
    String? version,
  ) async {
    final found = <int, ({int position, Map<String, dynamic> row})>{};
    int? total;

    for (final pageSize in _pageSizes) {
      final pull = await _feed.pull(pageSize);
      final after = version == null ? null : await _feed.version();
      final changed = pull == null || after != version;

      version = after;
      if (changed || pull.total != total) found.clear();
      if (changed) continue;

      total = pull.total;
      for (final (position, row) in pull.rows.indexed) {
        found[(row['id'] as num).toInt()] = (position: position, row: row);
      }

      if (found.length > total) found.clear();
      if (found.length == total) {
        final ordered = found.values.toList()
          ..sort((a, b) => a.position.compareTo(b.position));

        return (rows: [for (final e in ordered) e.row], version: version);
      }
    }

    throw const ApiFailure(
      reason: ApiReason.serverError,
      message: 'Your client list kept changing while it loaded. Try again.',
    );
  }
}
